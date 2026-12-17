"""Demo webcam cepat & mulus (non-mirror, 2-thread tracking + anti-flicker lock) -- Full DeepFace.
  python verify_webcam.py register --user-id 5 --name Andi   # simpan ke dataset/raw + processed + DB + template
  python verify_webcam.py verify   --user-id 1               # presensi 1:1 real-time
SPASI = ambil foto / catat presensi | C = auto-capture 6 foto (mode register)
1-9 = ganti user (mode verify) | M = balik kamera | ESC / Q = keluar"""
import argparse
import threading
import time
from datetime import datetime

import cv2
import numpy as np

from config import (DEEPFACE_DETECTORS, DEEPFACE_MODEL, DEEPFACE_MODELS,
                    PROC_DIR, REGISTER_CONSISTENCY_THRESHOLD, WEBCAM_DETECTOR,
                    load_threshold, templates_path_for)
from database import count_photos, get_person_name, log_verification
from face_utils import FaceDetector, extract_face_with_box, list_dataset, load_images, parse_folder
from matching import (append_template, check_same_person, load_templates,
                      save_templates, verify_claim)
from model import compute_embedding, compute_embeddings_batch, load_active_embedder
from photo_store import save_face
from webcam_ui import draw_webcam_overlay, open_camera

REASON_TEXT = {
    "WAJAH_TIDAK_TERDETEKSI": "Wajah tidak terdeteksi",
    "LEBIH_DARI_SATU_WAJAH": "Terdeteksi > 1 wajah",
    "WAJAH_TERLALU_KECIL": "Dekatkan wajah ke kamera",
    "FOTO_BURAM": "Foto buram, tahan posisi",
    "TERLALU_GELAP": "Cahaya terlalu gelap",
    "TERLALU_TERANG": "Cahaya terlalu terang",
}
PROMPTS = ["depan", "kiri", "kanan", "menunduk", "mengadah", "variasi"]
POSE = {"depan": "front", "kiri": "left", "kanan": "right", "menunduk": "down", "mengadah": "up", "variasi": "other"}


def _safe_name(uid, fallback=None):
    try:
        return get_person_name(uid) or fallback or f"User {uid}"
    except Exception:
        return fallback or f"User {uid}"


def _safe_count(uid):
    try:
        return count_photos(uid)
    except Exception:
        return None


def _safe_log(uid, score, threshold, matched, reason, predicted_uid=None):
    try:
        log_verification(uid, score, threshold, matched, reason, "webcam", predicted_uid)
        return True
    except Exception as exc:
        print(f"[WARN] Gagal simpan log ke MySQL: {exc}")
        return False


def _ensure_templates(embedder, tpl_path):
    if tpl_path.exists():
        return load_templates(tpl_path)
    templates = {}
    for folder, files in list_dataset(PROC_DIR).items():
        uid, name = parse_folder(folder)
        if uid is None:
            continue
        imgs = load_images(files)
        if len(imgs):
            embs = compute_embeddings_batch(embedder, imgs)
            if uid in templates:
                templates[uid]["embeddings"] = np.vstack([templates[uid]["embeddings"], embs])
            else:
                templates[uid] = {"name": name, "embeddings": embs}
    if templates:
        save_templates(templates, tpl_path)
    return templates


def _smooth_box(prev_box, new_box, alpha=0.60):
    if new_box is None:
        return None
    if prev_box is None:
        return new_box
    dx = abs(new_box[0] - prev_box[0])
    dy = abs(new_box[1] - prev_box[1])
    if max(dx, dy) > max(prev_box[2], new_box[2]) * 0.55:
        return new_box
    return tuple(int(round(alpha * n + (1.0 - alpha) * p)) for p, n in zip(prev_box, new_box))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("mode", choices=["register", "verify"])
    ap.add_argument("--user-id", type=int, required=True)
    ap.add_argument("--name", default=None)
    ap.add_argument("--cam", type=int, default=0)
    ap.add_argument("--model-name", default=DEEPFACE_MODEL, choices=list(DEEPFACE_MODELS))
    ap.add_argument("--detector", default=WEBCAM_DETECTOR, choices=list(DEEPFACE_DETECTORS))
    ap.add_argument("--flip", action="store_true", help="balik horizontal jika driver kamera membalik gambar")
    ap.add_argument("--auto", action="store_true", help="otomatis catat presensi saat wajah Verified (cooldown 5 dtk)")
    args = ap.parse_args()

    det = FaceDetector(args.detector)
    embedder = load_active_embedder(args.model_name)
    tpl_path = templates_path_for(args.model_name)
    templates = _ensure_templates(embedder, tpl_path)
    threshold = load_threshold(args.model_name) if args.mode == "verify" else 0.0

    WIN_NAME = f"LookIn DeepFace ({args.model_name})"
    cap = open_camera(args.cam)

    lock = threading.Lock()
    state = {
        "user_id": args.user_id,
        "person_name": _safe_name(args.user_id, args.name),
        "latest_frame": None,
        "box": None,
        "last_box_t": 0.0,
        "face": None,
        "pending_verify": None,   # (uid, face_rgb, q, ts)
        "reason": "WAJAH_TIDAK_TERDETEKSI",
        "q": 0.0,
        "status": "scanning",
        "b_title": _safe_name(args.user_id, args.name),
        "b_sub": "Mendeteksi...",
        "b_extra": "",
        "last_pred": None,
        "ema_score": None,
        "fail_streak": 0,
        "last_verified_t": 0.0,
        "auto_cap_left": 0,
        "last_cap_t": 0.0,
        "pose_idx": 0,
        "photo_count": _safe_count(args.user_id) if args.mode == "register" else None,
        "banner_msg": "",
        "banner_until": 0.0,
        "last_auto_log_t": 0.0,
        "stop": False,
    }

    def tracker_worker():
        nonlocal templates
        while True:
            with lock:
                if state["stop"]:
                    return
                frame = state["latest_frame"]
                state["latest_frame"] = None
                uid = state["user_id"]
                pname = state["person_name"]
                pose_i = state["pose_idx"]
                prev_box = state["box"]
                last_box_t = state["last_box_t"]
            if frame is None:
                time.sleep(0.01)
                continue

            box, face, reason, q = extract_face_with_box(det, frame)
            now = time.monotonic()

            if box is not None:
                smooth_b = _smooth_box(prev_box, box)
                last_box_t = now
            elif prev_box is not None and (now - last_box_t) <= 0.35:
                smooth_b = prev_box
            else:
                smooth_b = None

            if args.mode == "register":
                if face is None:
                    st = "rejected" if smooth_b is not None else "scanning"
                    b_sub = REASON_TEXT.get(reason, reason)
                    b_extra = f"Pose: {PROMPTS[pose_i % len(PROMPTS)]}"
                else:
                    st = "ready"
                    b_sub = "Siap Foto"
                    b_extra = f"Kualitas {q:.0f} | Pose: {PROMPTS[pose_i % len(PROMPTS)]}"
                with lock:
                    state.update(box=smooth_b, last_box_t=last_box_t, face=face,
                                 reason=reason, q=q, status=st, b_title=pname,
                                 b_sub=b_sub, b_extra=b_extra)
                    if (face is not None and state["auto_cap_left"] > 0
                            and now - state["last_cap_t"] >= 0.45):
                        emb = compute_embedding(embedder, face)
                        existing = templates.get(uid)
                        if existing is not None:
                            ok_same, sim = check_same_person(
                                emb, existing["embeddings"], min_similarity=REGISTER_CONSISTENCY_THRESHOLD
                            )
                            if not ok_same:
                                state["auto_cap_left"] = 0
                                state["banner_msg"] = f"Ditolak: wajah berbeda dari pemilik akun ({sim:.2f})"
                                state["banner_until"] = now + 3.0
                                continue
                        pose_name = PROMPTS[state["pose_idx"] % len(PROMPTS)]
                        rel = save_face(face, uid, args.name or pname,
                                        POSE[pose_name], q, source="webcam", raw_bgr=frame)
                        append_template(uid, args.name or pname, emb, path=tpl_path)
                        templates = load_templates(tpl_path)
                        state["pose_idx"] += 1
                        state["auto_cap_left"] -= 1
                        state["last_cap_t"] = now
                        n_tot = _safe_count(uid)
                        state["photo_count"] = n_tot
                        state["banner_msg"] = f"Tersimpan: {rel} ({n_tot if n_tot is not None else '?'} foto)"
                        state["banner_until"] = now + 2.5
            else:
                with lock:
                    state["box"] = smooth_b
                    state["last_box_t"] = last_box_t
                    state["face"] = face
                    state["reason"] = reason
                    state["q"] = q
                    entry = templates.get(uid)
                    if entry is None:
                        state.update(status="rejected", b_title=pname, b_sub="Belum Terdaftar",
                                     b_extra="Daftar dulu atau enroll_from_folder.py",
                                     last_pred=None, pending_verify=None)
                    elif smooth_b is None:
                        if now - last_box_t > 0.45:
                            state.update(status="scanning", b_title=pname, b_sub="Mendeteksi...",
                                         b_extra="", last_pred=None, ema_score=None,
                                         fail_streak=0, pending_verify=None)
                    elif face is not None:
                        state["pending_verify"] = (uid, face, q, now)
                    else:
                        # Frame sempat blur/miring saat wajah bergerak: tahan status Verified sementara (1.2 dtk)
                        held_ok = state["status"] == "verified" and (now - state["last_verified_t"] <= 1.2)
                        if not held_ok:
                            state.update(status="rejected", b_title=pname,
                                         b_sub=REASON_TEXT.get(reason, reason), b_extra="")
            time.sleep(0.01)

    def verify_worker():
        while True:
            with lock:
                if state["stop"]:
                    return
                job = state["pending_verify"]
                state["pending_verify"] = None
            if job is None:
                time.sleep(0.015)
                continue

            uid, face, q, _ = job
            emb = compute_embedding(embedder, face)
            now = time.monotonic()

            with lock:
                if state["user_id"] != uid:
                    continue
                pname = state["person_name"]
                entry = templates.get(uid)
                if entry is None:
                    continue
                res = verify_claim(emb, uid, templates, threshold)
                raw_score = res["score"]
                ema = raw_score if state["ema_score"] is None else (0.65 * raw_score + 0.35 * state["ema_score"])
                state["ema_score"] = ema

                score_eff = ema if not res["cross_identity"] else raw_score
                matched = (score_eff >= threshold) and not res["cross_identity"]
                pred_info = (score_eff, matched, res["predicted_uid"], res["predicted_name"], res["predicted_score"])

                if matched:
                    state["fail_streak"] = 0
                    state["last_verified_t"] = now
                    state.update(status="verified", b_title=pname, b_sub="Verified",
                                 b_extra=f"Skor {score_eff * 100:.1f}%", last_pred=pred_info)
                    if args.auto and now - state["last_auto_log_t"] >= 5.0:
                        state["last_auto_log_t"] = now
                        _safe_log(uid, score_eff, threshold, True, "OK", res["predicted_uid"])
                        jam = datetime.now().strftime("%H:%M:%S")
                        state["banner_msg"] = f"Presensi Tercatat Otomatis ({pname}) - {jam}"
                        state["banner_until"] = now + 3.0
                        print(f"[PRESENSI AUTO] user_id={uid} ({pname}) skor={score_eff:.3f} jam={jam}")
                else:
                    state["fail_streak"] += 1
                    # Tolak langsung jika wajah cocok ke akun lain, atau gagal 2 frame berturut-turut
                    hold_verified = (
                        not res["cross_identity"]
                        and state["status"] == "verified"
                        and state["fail_streak"] < 2
                        and (now - state["last_verified_t"] <= 1.2)
                    )
                    if not hold_verified:
                        state.update(status="rejected", b_title=pname, b_sub="Tidak Cocok",
                                     b_extra=f"Skor {raw_score * 100:.1f}%", last_pred=pred_info)

    t_track = threading.Thread(target=tracker_worker, daemon=True)
    t_track.start()
    t_ver = None
    if args.mode == "verify":
        t_ver = threading.Thread(target=verify_worker, daemon=True)
        t_ver.start()

    flip_cam = args.flip
    try:
        while True:
            ok, frame = cap.read()
            if not ok:
                break
            if flip_cam:
                frame = cv2.flip(frame, 1)

            now = time.monotonic()
            with lock:
                state["latest_frame"] = frame
                uid = state["user_id"]
                pname = state["person_name"]
                cur_box = state["box"]
                cur_status = state["status"]
                b_title = state["b_title"]
                b_sub = state["b_sub"]
                b_extra = state["b_extra"]
                pose_i = state["pose_idx"]
                b_msg = state["banner_msg"]
                b_until = state["banner_until"]
                last_pred = state["last_pred"]
                cur_face = state["face"]
                cur_reason = state["reason"]
                cur_q = state["q"]
                n_now = state["photo_count"]

            if args.mode == "register":
                cnt_txt = f"{n_now} foto" if n_now is not None else ""
                head = f"Registrasi DeepFace ({args.model_name}): {pname} (ID {uid}) | Hadap: {PROMPTS[pose_i % len(PROMPTS)].upper()}  {cnt_txt}"
                sub = b_msg if now < b_until else "Folder otomatis dibuat di dataset/raw & dataset/processed"
                footer = "SPASI: ambil 1 foto | C: auto-ambil 6 foto | M: balik kamera | ESC/Q: keluar"
            else:
                head = f"Presensi DeepFace ({args.model_name}) - {pname} (ID {uid} | Thr {threshold:.2f})"
                sub = b_msg if now < b_until else "Posisikan wajah di kamera, tekan SPASI untuk catat presensi"
                footer = "SPASI: catat presensi | 1-9: ganti user | M: balik kamera | ESC/Q: keluar"

            view = draw_webcam_overlay(
                frame, header=head, sub_msg=sub, footer=footer,
                box=cur_box, status=cur_status,
                badge_title=b_title, badge_sub=b_sub, badge_extra=b_extra,
            )
            cv2.imshow(WIN_NAME, view)

            k = cv2.waitKey(1) & 0xFF
            if k in (27, ord("q"), ord("Q")) or cv2.getWindowProperty(WIN_NAME, cv2.WND_PROP_VISIBLE) < 1:
                break
            if k in (ord("m"), ord("M")):
                flip_cam = not flip_cam
                with lock:
                    state["banner_msg"] = f"Mode kamera: {'Mirror' if flip_cam else 'Normal (Non-Mirror)'}"
                    state["banner_until"] = now + 2.0
                continue
            if args.mode == "register" and k in (ord("c"), ord("C")):
                with lock:
                    state["auto_cap_left"] = 6
                    state["banner_msg"] = "Auto-capture 6 pose dimulai... ubah pose perlahan"
                    state["banner_until"] = now + 2.5
                continue
            if args.mode == "verify" and ord("1") <= k <= ord("9"):
                new_uid = k - ord("0")
                new_name = _safe_name(new_uid)
                with lock:
                    state["user_id"] = new_uid
                    state["person_name"] = new_name
                    state["b_title"] = new_name
                    state["b_sub"] = "Mendeteksi..."
                    state["b_extra"] = ""
                    state["status"] = "scanning"
                    state["last_pred"] = None
                    state["ema_score"] = None
                    state["fail_streak"] = 0
                    state["last_verified_t"] = 0.0
                    state["pending_verify"] = None
                    state["banner_msg"] = f"Pindah target ke {new_name} (ID {new_uid})"
                    state["banner_until"] = now + 2.0
                continue
            if k != 32:
                continue

            if args.mode == "register":
                if cur_face is None:
                    with lock:
                        state["banner_msg"] = f"Ditolak: {REASON_TEXT.get(cur_reason, cur_reason)}"
                        state["banner_until"] = now + 2.5
                    continue
                emb = compute_embedding(embedder, cur_face)
                existing = templates.get(uid)
                if existing is not None:
                    ok_same, sim = check_same_person(
                        emb, existing["embeddings"], min_similarity=REGISTER_CONSISTENCY_THRESHOLD
                    )
                    if not ok_same:
                        with lock:
                            state["banner_msg"] = f"Ditolak: wajah berbeda dari pemilik akun ({sim:.2f})"
                            state["banner_until"] = now + 3.0
                        continue
                pose_name = PROMPTS[pose_i % len(PROMPTS)]
                rel = save_face(cur_face, uid, args.name or pname,
                                POSE[pose_name], cur_q, source="webcam", raw_bgr=frame)
                append_template(uid, args.name or pname, emb, path=tpl_path)
                templates = load_templates(tpl_path)
                n_tot = _safe_count(uid)
                with lock:
                    state["pose_idx"] += 1
                    state["photo_count"] = n_tot
                    state["banner_msg"] = f"Tersimpan ({n_tot if n_tot is not None else '?'} foto): {rel}"
                    state["banner_until"] = now + 3.0
                print(f"[REGISTER] {rel} tersimpan ke dataset/raw & dataset/processed + template DeepFace")
            else:
                if uid not in templates:
                    with lock:
                        state["banner_msg"] = f"{pname} belum punya template wajah. Daftar dulu."
                        state["banner_until"] = now + 3.0
                    continue
                if last_pred is None:
                    with lock:
                        state["banner_msg"] = "Wajah belum siap/valid untuk dicatat"
                        state["banner_until"] = now + 2.5
                    continue
                score, matched, pred_uid, _, _ = last_pred
                _safe_log(uid, score, threshold, matched, "OK", pred_uid)
                jam = datetime.now().strftime("%H:%M:%S")
                with lock:
                    if matched:
                        state["banner_msg"] = f"BERHASIL PRESENSI - {pname} ({score * 100:.1f}%) | {jam}"
                        print(f"[PRESENSI BERHASIL] user_id={uid} ({pname}) skor={score:.3f} jam={jam}")
                    else:
                        state["banner_msg"] = f"DITOLAK - Wajah tidak cocok dengan {pname} ({score * 100:.1f}%)"
                        print(f"[DITOLAK] target user_id={uid} ({pname}) skor={score:.3f}")
                    state["banner_until"] = now + 3.5
    finally:
        with lock:
            state["stop"] = True
        t_track.join(timeout=1.0)
        if t_ver is not None:
            t_ver.join(timeout=1.0)
        cap.release()
        cv2.destroyAllWindows()


if __name__ == "__main__":
    main()
