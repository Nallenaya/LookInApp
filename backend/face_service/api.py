"""Layanan pengenalan wajah untuk Laravel/Flutter (FastAPI) -- Full DeepFace.
Jalankan:  uvicorn api:app --host 0.0.0.0 --port 8001
Dokumentasi & uji coba interaktif: http://localhost:8001/docs

PENTING (keamanan identitas): endpoint /verify bersifat 1:1. user_id HARUS diambil
oleh backend Laravel dari token login, bukan dikirim mentah dari aplikasi Flutter.

Dengan Full DeepFace, foto yang didaftarkan lewat /register langsung dideteksi,
di-align, dan diekstrak embedding-nya ke template sehingga karyawan baru bisa langsung presensi."""
import io
import os
import subprocess
import sys
import threading
from datetime import datetime
from typing import Annotated, Optional

import cv2
import mysql.connector
import numpy as np
from fastapi import FastAPI, File, Form, Header, HTTPException, Request, UploadFile
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from PIL import Image, ImageOps

from config import (API_KEY, BASE_DIR, DEEPFACE_DETECTOR, DEEPFACE_MODEL,
                    MIN_REGISTER_POSES, PROC_DIR, REGISTER_CONSISTENCY_THRESHOLD,
                    REPORT_DIR, TEMPLATES_PATH, WEBCAM_DETECTOR, _slug,
                    load_threshold)
from database import count_photos, get_conn, get_person_name, list_users, log_verification
from face_utils import FaceDetector, extract_face, extract_face_with_box, list_dataset, load_images, parse_folder
from matching import (append_template, check_identity_consistency,
                      check_same_person, load_templates, save_templates, verify_claim)
from model import compute_embedding, compute_embeddings_batch, load_active_embedder, model_fingerprint
from photo_store import delete_user_photos, save_face

app = FastAPI(title=f"LookIn Face Service (DeepFace - {DEEPFACE_MODEL})")
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)
DETECTOR = FaceDetector(DEEPFACE_DETECTOR, fallback_backend="mtcnn")
LIVE_DETECTOR = DETECTOR if WEBCAM_DETECTOR == DEEPFACE_DETECTOR else FaceDetector(WEBCAM_DETECTOR, fallback_backend="mtcnn")
_INFER_LOCK = threading.Lock()
_STATE_LOCK = threading.Lock()
S = {}                      # state model (diganti utuh saat reload)
RETRAIN = {"state": "idle", "started_at": None, "finished_at": None, "message": ""}
_RETRAIN_LOCK = threading.Lock()
RETRAIN_LOG = REPORT_DIR / "retrain.log"


def _build_all_templates(mdl):
    """Bangun ulang template embedding DeepFace dari semua folder dataset/processed."""
    templates = {}
    for folder, files in list_dataset(PROC_DIR).items():
        uid, name = parse_folder(folder)
        if uid is None:
            continue
        imgs = load_images(files)
        if len(imgs):
            embs = compute_embeddings_batch(mdl, imgs)
            if uid in templates:
                templates[uid]["embeddings"] = np.vstack([templates[uid]["embeddings"], embs])
            else:
                templates[uid] = {"name": name, "embeddings": embs}
    save_templates(templates)
    return templates


def _sync_user_template(uid, person_name=None):
    """Ekstrak ulang seluruh embedding DeepFace user_id dari foldernya di dataset/processed."""
    st = _snapshot()
    mdl = st["model"]
    if mdl is None:
        return
    files = []
    resolved_name = person_name
    for d in sorted(PROC_DIR.glob(f"{int(uid)}_*")):
        if d.is_dir():
            if not resolved_name:
                resolved_name = d.name.split("_", 1)[1]
            files.extend(sorted(p for p in d.iterdir() if p.is_file()))
    templates = load_templates()
    if not files:
        templates.pop(int(uid), None)
    else:
        imgs = load_images(files)
        if len(imgs):
            embs = compute_embeddings_batch(mdl, imgs)
            templates[int(uid)] = {"name": resolved_name or f"User {uid}", "embeddings": embs}
    save_templates(templates)
    with _STATE_LOCK:
        S["templates"] = templates


def load_state():
    """Muat model DeepFace + template embedding + threshold."""
    with _STATE_LOCK:
        mdl = load_active_embedder(DEEPFACE_MODEL)
        templates = load_templates() if TEMPLATES_PATH.exists() else _build_all_templates(mdl)
        S.update(
            model=mdl,
            templates=templates,
            version=model_fingerprint(DEEPFACE_MODEL),
            threshold=load_threshold(DEEPFACE_MODEL),
        )


def _snapshot():
    with _STATE_LOCK:
        return dict(S)


load_state()


@app.exception_handler(mysql.connector.Error)
def _db_error_handler(_request: Request, exc: mysql.connector.Error):
    return JSONResponse(
        status_code=503,
        content={
            "success": False,
            "reason": "DATABASE_ERROR",
            "message": f"Koneksi/query MySQL gagal: {exc.msg}. Pastikan MySQL aktif dan sudah menjalankan `python database.py`.",
        },
    )


# 5 pose dari halaman Registrasi Wajah Admin Web + alias bahasa Indonesia
POSE_ALIASES = {
    "front": "front", "depan": "front",
    "left": "left", "kiri": "left", "samping_kiri": "left",
    "right": "right", "kanan": "right", "samping_kanan": "right",
    "down": "down", "menunduk": "down", "sedikit_menunduk": "down",
    "up": "up", "mengadah": "up", "sedikit_mengadah": "up",
}


def _normalize_pose(pose: str) -> str:
    key = (pose or "").strip().lower().replace(" ", "_")
    return POSE_ALIASES.get(key, "other")


def _auth(key):
    if API_KEY and key != API_KEY:
        raise HTTPException(401, "API key salah")


def _decode_bgr_with_exif(data: bytes):
    """Decode bytes gambar menjadi BGR dan hormati orientasi EXIF (kamera HP/galeri)."""
    try:
        with Image.open(io.BytesIO(data)) as pil_img:
            transposed = ImageOps.exif_transpose(pil_img)
            rgb = transposed.convert("RGB")
            return cv2.cvtColor(np.asarray(rgb, dtype=np.uint8), cv2.COLOR_RGB2BGR)
    except Exception:
        arr = np.frombuffer(data, np.uint8)
        return cv2.imdecode(arr, cv2.IMREAD_COLOR)


def _read(upload: UploadFile):
    data = upload.file.read()
    if not data:
        raise HTTPException(400, "File gambar kosong")
    bgr = _decode_bgr_with_exif(data)
    if bgr is None:
        raise HTTPException(400, "File bukan gambar yang valid")
    return bgr


def _detect_face_bytes(data: bytes, return_bgr=False):
    """Deteksi + align + crop + cek kualitas DeepFace dari bytes."""
    if not data:
        return (None, "FILE_KOSONG", 0.0, None) if return_bgr else (None, "FILE_KOSONG", 0.0)
    bgr = _decode_bgr_with_exif(data)
    if bgr is None:
        return (None, "FILE_TIDAK_VALID", 0.0, None) if return_bgr else (None, "FILE_TIDAK_VALID", 0.0)
    with _INFER_LOCK:
        face, reason, q = extract_face(DETECTOR, bgr)
    return (face, reason, q, bgr) if return_bgr else (face, reason, q)


def _detect_face(upload: UploadFile, return_bgr=False):
    """Deteksi + align + crop + cek kualitas DeepFace. Return (face_rgb | None, reason, quality[, bgr])."""
    bgr = _read(upload)
    with _INFER_LOCK:
        face, reason, q = extract_face(DETECTOR, bgr)
    return (face, reason, q, bgr) if return_bgr else (face, reason, q)


# ------------------------------------------------------------------ status
@app.get("/health")
def health():
    st = _snapshot()
    db_status = "ok"
    try:
        conn = get_conn()
        conn.close()
    except mysql.connector.Error as exc:
        db_status = f"error: {exc.msg}"
    return {
        "status": "ok" if db_status == "ok" else "degraded",
        "database": db_status,
        "model_type": f"deepface-{_slug(DEEPFACE_MODEL)}",
        "model_name": DEEPFACE_MODEL,
        "model_loaded": st["model"] is not None,
        "model_version": st["version"],
        "known_user_ids": sorted(st["templates"].keys()),
        "threshold": st["threshold"],
        "register_consistency_threshold": REGISTER_CONSISTENCY_THRESHOLD,
        "min_register_poses": MIN_REGISTER_POSES,
        "detector": DETECTOR.kind,
        "retrain": dict(RETRAIN),
    }


@app.get("/users")
def users(x_api_key: Annotated[str, Header()] = ""):
    _auth(x_api_key)
    known = set(_snapshot()["templates"].keys())
    return [{"user_id": u, "name": n, "photos": c, "templates": c, "in_model": u in known}
            for u, n, c in list_users()]


# ------------------------------------------------------------------ registrasi
def _register_response(user_id, saved, details=None):
    st = _snapshot()
    n = count_photos(user_id)
    in_model = int(user_id) in st["templates"]
    out = {
        "success": saved > 0,
        "user_id": user_id,
        "saved": saved,
        "photos": n,
        "templates": n,                                  # nama lama, dipertahankan untuk IF
        "in_current_model": in_model,
        "needs_retrain": saved > 0 and not in_model,
        "message": ("Foto & embedding DeepFace tersimpan. Karyawan langsung siap presensi."
                    if saved > 0 and in_model else
                    "Foto tersimpan. Sinkronkan template dulu (POST /retrain)."
                    if saved > 0 else "Tidak ada foto yang valid."),
    }
    if details is not None:
        out["details"] = details
    return out


@app.post("/register")
def register(
    user_id: Annotated[int, Form()],
    file: Annotated[UploadFile, File()],
    pose: Annotated[str, Form()] = "front",
    person_name: Annotated[Optional[str], Form()] = None,
    replace: Annotated[bool, Form()] = False,
    x_api_key: Annotated[str, Header()] = "",
):
    """Simpan SATU foto wajah & ekstrak template DeepFace. Panggil per pose (front/left/right/down/up)."""
    _auth(x_api_key)
    norm_pose = _normalize_pose(pose)
    face, reason, q, bgr = _detect_face(file, return_bgr=True)
    if face is None:
        return {"success": False, "reason": reason, "pose": norm_pose,
                "message": "Foto ditolak, ulangi."}

    st = _snapshot()
    mdl = st["model"]
    emb = None
    if mdl is not None:
        with _INFER_LOCK:
            emb = compute_embedding(mdl, face)
        existing = st["templates"].get(int(user_id))
        if not replace and existing is not None:
            ok_same, sim = check_same_person(
                emb, existing["embeddings"], min_similarity=REGISTER_CONSISTENCY_THRESHOLD
            )
            if not ok_same:
                return {
                    "success": False,
                    "reason": "WAJAH_TIDAK_KONSISTEN",
                    "pose": norm_pose,
                    "similarity": round(sim, 4),
                    "threshold": REGISTER_CONSISTENCY_THRESHOLD,
                    "message": "Foto ditolak: wajah tidak cocok dengan wajah pemilik akun yang sudah terdaftar.",
                }

    if replace:
        delete_user_photos(user_id, source="api")
    save_face(face, user_id, person_name, norm_pose, q, source="api", raw_bgr=bgr)
    if mdl is not None and emb is not None:
        if replace:
            _sync_user_template(user_id, person_name)
        else:
            append_template(user_id, person_name or get_person_name(user_id), emb)
            with _STATE_LOCK:
                S["templates"] = load_templates()
    out = _register_response(user_id, 1)
    out.update(reason="OK", pose=norm_pose)
    return out


@app.post("/register-batch")
def register_batch(
    user_id: Annotated[int, Form()],
    person_name: Annotated[Optional[str], Form()] = None,
    replace: Annotated[bool, Form()] = True,
    min_poses: Annotated[int, Form()] = MIN_REGISTER_POSES,
    front: Annotated[Optional[UploadFile], File()] = None,
    left: Annotated[Optional[UploadFile], File()] = None,
    right: Annotated[Optional[UploadFile], File()] = None,
    down: Annotated[Optional[UploadFile], File()] = None,
    up: Annotated[Optional[UploadFile], File()] = None,
    x_api_key: Annotated[str, Header()] = "",
):
    """Simpan hingga 5 pose sekaligus (sesuai form Registrasi Wajah Web Admin IF).
    Semua foto pose yang diunggah wajib valid (terdeteksi wajah) DAN milik satu orang yang sama."""
    _auth(x_api_key)
    uploads = [(p, f) for p, f in (
        ("front", front), ("left", left), ("right", right), ("down", down), ("up", up)
    ) if f is not None]
    if not uploads:
        raise HTTPException(400, "Minimal 1 foto pose harus diunggah.")

    results, valid = [], []
    for pose_name, upload in uploads:
        raw_bytes = upload.file.read()
        face, reason, q, bgr = _detect_face_bytes(raw_bytes, return_bgr=True)
        results.append({"pose": pose_name, "success": face is not None, "reason": reason})
        if face is not None:
            valid.append((pose_name, face, q, bgr))

    required_poses = max(1, int(min_poses))
    if len(uploads) < required_poses or len(valid) < len(uploads):
        failed = [f"{r['pose']} ({r['reason']})" for r in results if not r["success"]]
        n_photos = count_photos(user_id)
        in_model = int(user_id) in _snapshot()["templates"]
        msg = (
            f"Registrasi ditolak: minimal {required_poses} foto pose wajib diunggah."
            if len(uploads) < required_poses
            else f"Registrasi ditolak: semua foto pose harus valid dan terdeteksi wajah (gagal: {', '.join(failed)})."
        )
        return {
            "success": False,
            "user_id": user_id,
            "saved": 0,
            "photos": n_photos,
            "templates": n_photos,
            "in_current_model": in_model,
            "needs_retrain": False,
            "reason": "POSE_TIDAK_LENGKAP",
            "details": results,
            "message": msg,
        }

    st = _snapshot()
    mdl = st["model"]
    if mdl is not None and len(valid) >= 2:
        with _INFER_LOCK:
            embs = compute_embeddings_batch(mdl, [face for _, face, _, _ in valid])
        pose_list = [pose_name for pose_name, _, _, _ in valid]
        ok_same, bad_idx, cons_info = check_identity_consistency(
            embs, pose_names=pose_list, min_similarity=REGISTER_CONSISTENCY_THRESHOLD
        )
        for idx, res_item in enumerate(results):
            res_item["consistency_score"] = cons_info["scores"][idx]
        if not ok_same:
            bad_poses = [pose_list[i] for i in bad_idx]
            n_photos = count_photos(user_id)
            in_model = int(user_id) in st["templates"]
            return {
                "success": False,
                "user_id": user_id,
                "saved": 0,
                "photos": n_photos,
                "templates": n_photos,
                "in_current_model": in_model,
                "needs_retrain": False,
                "reason": "WAJAH_TIDAK_KONSISTEN",
                "details": results,
                "consistency": cons_info,
                "message": (
                    "Registrasi ditolak: seluruh foto pose harus milik satu orang yang sama "
                    f"(wajah berbeda terdeteksi pada pose: {', '.join(bad_poses)})."
                ),
            }
        if not replace and int(user_id) in st["templates"]:
            anchor_idx = cons_info["anchor_index"]
            ok_exist, sim_exist = check_same_person(
                embs[anchor_idx], st["templates"][int(user_id)]["embeddings"],
                min_similarity=REGISTER_CONSISTENCY_THRESHOLD,
            )
            if not ok_exist:
                n_photos = count_photos(user_id)
                return {
                    "success": False,
                    "user_id": user_id,
                    "saved": 0,
                    "photos": n_photos,
                    "templates": n_photos,
                    "in_current_model": True,
                    "needs_retrain": False,
                    "reason": "WAJAH_TIDAK_KONSISTEN",
                    "details": results,
                    "similarity": round(sim_exist, 4),
                    "message": "Registrasi ditolak: wajah tidak cocok dengan pemilik akun yang sudah terdaftar.",
                }

    if replace:
        delete_user_photos(user_id, source="api")
    for pose_name, face, q, bgr in valid:
        save_face(face, user_id, person_name, pose_name, q, source="api", raw_bgr=bgr)
    _sync_user_template(user_id, person_name)
    out = _register_response(user_id, len(valid), results)
    out["reason"] = "OK"
    return out


@app.delete("/register/{user_id}")
def unregister(user_id: int, include_dataset: bool = False,
               x_api_key: Annotated[str, Header()] = ""):
    """Hapus foto terdaftar via API. include_dataset=true juga menghapus foto dataset user itu."""
    _auth(x_api_key)
    n = delete_user_photos(user_id, source=None if include_dataset else "api",
                           include_raw=include_dataset)
    if include_dataset:
        with _STATE_LOCK:
            S["templates"] = load_templates()
    else:
        _sync_user_template(user_id)
    return {"deleted": n, "needs_retrain": False}


# ------------------------------------------------------------------ verifikasi
def _fail(user_id, reason, thr, predicted=None, score=None, message=None):
    log_verification(user_id, score, thr, False, reason, "api", predicted)
    out = {"success": False, "matched": False, "reason": reason,
           "score": score, "threshold": thr, "user_id": user_id}
    if message:
        out["message"] = message
    return out


_DETECT_MESSAGES = {
    "WAJAH_TIDAK_TERDETEKSI": "Posisikan wajah di dalam bingkai.",
    "LEBIH_DARI_SATU_WAJAH": "Pastikan hanya satu wajah di dalam bingkai.",
    "WAJAH_TERLALU_KECIL": "Dekatkan wajah ke dalam bingkai.",
    "FOTO_BURAM": "Tahan posisi sebentar, gambar masih buram.",
    "TERLALU_GELAP": "Pencahayaan terlalu gelap.",
    "TERLALU_TERANG": "Pencahayaan terlalu silau.",
}


@app.post("/detect-face")
def detect_face(
    file: Annotated[UploadFile, File()],
    x_api_key: Annotated[str, Header()] = "",
):
    """Deteksi cepat posisi & kualitas wajah di dalam bingkai oval (tanpa log verifikasi)."""
    _auth(x_api_key)
    bgr = _read(file)
    h, w = bgr.shape[:2]
    with _INFER_LOCK:
        box, face, reason, _ = extract_face_with_box(LIVE_DETECTOR, bgr)

    if face is None or box is None:
        return {
            "aligned": False,
            "reason": reason,
            "message": _DETECT_MESSAGES.get(reason, "Posisikan wajah di dalam bingkai."),
        }

    bx, by, bw, bh = box
    fw = bw / float(max(w, 1))
    fh = bh / float(max(h, 1))
    cx = (bx + bw / 2.0) / float(max(w, 1))
    cy = (by + bh / 2.0) / float(max(h, 1))

    if fw < 0.20 or fh < 0.24:
        return {
            "aligned": False,
            "reason": "WAJAH_TERLALU_KECIL",
            "message": "Dekatkan wajah ke dalam bingkai.",
        }
    if fw > 0.78 or fh > 0.85:
        return {
            "aligned": False,
            "reason": "FACE_TOO_CLOSE",
            "message": "Jauhkan wajah sedikit dari bingkai.",
        }
    if ((cx - 0.50) / 0.17) ** 2 + ((cy - 0.45) / 0.21) ** 2 > 1.0:
        return {
            "aligned": False,
            "reason": "OFF_CENTER",
            "message": "Geser wajah tepat ke tengah bingkai.",
        }

    return {
        "aligned": True,
        "reason": "OK",
        "message": "Wajah tepat di bingkai. Memproses presensi...",
    }


@app.post("/verify")
def verify(
    user_id: Annotated[int, Form()],
    file: Annotated[UploadFile, File()],
    x_api_key: Annotated[str, Header()] = "",
):
    """Apakah wajah di foto ini = wajah milik akun user_id? (1:1 via DeepFace cosine similarity)."""
    _auth(x_api_key)
    st = _snapshot()
    thr = st["threshold"]
    if st["model"] is None:
        return _fail(user_id, "MODEL_BELUM_ADA", thr,
                     message="Model DeepFace belum dimuat. Panggil POST /reload.")
    entry = st["templates"].get(int(user_id))
    if entry is None:
        reason = "AKUN_BELUM_DI_MODEL" if count_photos(user_id) > 0 else "WAJAH_BELUM_TERDAFTAR"
        msg = ("Foto sudah ada tetapi template belum disinkronkan. Panggil POST /reload atau POST /retrain."
               if reason == "AKUN_BELUM_DI_MODEL" else "Wajah akun ini belum didaftarkan.")
        return _fail(user_id, reason, thr, message=msg)

    face, reason, _ = _detect_face(file)
    if face is None:
        return _fail(user_id, reason, thr)

    with _INFER_LOCK:
        emb = compute_embedding(st["model"], face)
    res = verify_claim(emb, user_id, st["templates"], thr)
    score = res["score"]
    matched = res["matched"]
    predicted_uid = res["predicted_uid"]
    person_name = get_person_name(user_id) or entry.get("name")
    log_verification(user_id, score, thr, matched, "OK", "api", predicted_uid)
    label = person_name or f"User {user_id}"
    return {
        "success": True,
        "matched": bool(matched),
        "reason": "OK",
        "message": f"Berhasil presensi ({label})" if matched else f"Wajah tidak cocok dengan {label}",
        "score": round(score, 4),
        "threshold": thr,
        "user_id": user_id,
        "person_name": person_name,
    }


# ------------------------------------------------------------------ model: reload & retrain/sync
@app.post("/reload")
def reload_model(x_api_key: Annotated[str, Header()] = ""):
    """Muat ulang model & template DeepFace dari disk tanpa restart."""
    _auth(x_api_key)
    load_state()
    st = _snapshot()
    return {"reloaded": True, "model_version": st["version"],
            "known_user_ids": sorted(st["templates"].keys())}


def _retrain_job():
    try:
        env = {**os.environ, "PYTHONIOENCODING": "utf-8"}
        with open(RETRAIN_LOG, "w", encoding="utf-8") as f:
            rc = subprocess.run(
                [sys.executable, "train.py", "--model-name", DEEPFACE_MODEL],
                cwd=str(BASE_DIR), stdout=f, stderr=subprocess.STDOUT, env=env).returncode
        if rc == 0:
            load_state()
            RETRAIN.update(state="done", message="Template & kalibrasi DeepFace baru aktif.")
        else:
            RETRAIN.update(state="failed", message=f"train.py gagal (kode {rc}). Lihat reports/retrain.log")
    except Exception as exc:  # noqa
        RETRAIN.update(state="failed", message=str(exc))
    finally:
        RETRAIN["finished_at"] = datetime.now().isoformat(timespec="seconds")


@app.post("/retrain")
def retrain(x_api_key: Annotated[str, Header()] = ""):
    """Bangun ulang template embedding & kalibrasi threshold DeepFace dari semua foto di dataset/processed."""
    _auth(x_api_key)
    with _RETRAIN_LOCK:
        if RETRAIN["state"] == "running":
            return {"started": False, "message": "Sinkronisasi template sedang berjalan.", **RETRAIN}
        RETRAIN.update(state="running", started_at=datetime.now().isoformat(timespec="seconds"),
                       finished_at=None, message="Membangun ulang template & kalibrasi DeepFace...")
    threading.Thread(target=_retrain_job, daemon=True).start()
    return {"started": True, **RETRAIN}


@app.get("/train-status")
def train_status(x_api_key: Annotated[str, Header()] = ""):
    _auth(x_api_key)
    tail = ""
    if RETRAIN_LOG.exists():
        tail = "\n".join(RETRAIN_LOG.read_text(encoding="utf-8", errors="replace").splitlines()[-15:])
    return {**RETRAIN, "log_tail": tail}
