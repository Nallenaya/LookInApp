"""Pencocokan embedding DeepFace (cosine similarity), validasi konsistensi identitas, & template.
Dipakai bersama oleh evaluate.py, enroll_from_folder.py, verify_webcam.py, dan api.py."""
import json
from pathlib import Path

import numpy as np

from config import CROSS_IDENTITY_MARGIN, REGISTER_CONSISTENCY_THRESHOLD, TEMPLATES_PATH


def cosine_sim(a, b):
    """Cosine similarity antara vektor/matriks yang sudah L2-normalized."""
    return np.asarray(a, dtype="float32") @ np.asarray(b, dtype="float32").T


def match_score(query_emb, user_embs):
    """Skor kecocokan 1:1 untuk satu user (rata-rata centroid & median similarity).
    Mengakomodasi variasi pose sekaligus mencegah template campuran/outlier meloloskan dua orang."""
    arr = np.asarray(user_embs, dtype="float32")
    if arr.ndim == 1:
        arr = arr[None, :]
    if len(arr) == 0:
        return 0.0
    q = np.asarray(query_emb, dtype="float32")
    sims = arr @ q
    if len(sims) == 1:
        return float(sims[0])
    centroid = arr.mean(axis=0)
    c_norm = float(np.linalg.norm(centroid))
    centroid_sim = float(q @ (centroid / max(c_norm, 1e-8)))
    median_sim = float(np.median(sims))
    return float(0.5 * centroid_sim + 0.5 * median_sim)


def check_identity_consistency(embs, pose_names=None, min_similarity=REGISTER_CONSISTENCY_THRESHOLD):
    """Pastikan seluruh embedding dalam 1 batch registrasi berasal dari ORANG YANG SAMA.
    Anchor menggunakan medoid (foto dengan rata-rata kemiripan tertinggi terhadap foto lain).
    Return (is_consistent: bool, inconsistent_indices: list[int], info: dict)."""
    arr = np.asarray(embs, dtype="float32")
    if arr.ndim != 2 or len(arr) <= 1:
        return True, [], {"anchor_index": 0, "scores": [1.0] * len(arr), "min_similarity": 1.0}

    S = arr @ arr.T
    S_no_diag = S.copy()
    np.fill_diagonal(S_no_diag, np.nan)
    anchor_idx = int(np.nanargmax(np.nanmean(S_no_diag, axis=1)))

    anchor_sims = S[:, anchor_idx]
    bad_indices = [
        i for i in range(len(arr))
        if i != anchor_idx and float(anchor_sims[i]) < float(min_similarity)
    ]
    info = {
        "anchor_index": anchor_idx,
        "anchor_pose": pose_names[anchor_idx] if pose_names else str(anchor_idx),
        "threshold": float(min_similarity),
        "min_similarity": float(anchor_sims.min()),
        "scores": [round(float(v), 4) for v in anchor_sims],
    }
    return len(bad_indices) == 0, bad_indices, info


def check_same_person(new_emb, existing_embs, min_similarity=REGISTER_CONSISTENCY_THRESHOLD):
    """Cek apakah embedding baru konsisten dengan template existing milik user_id."""
    arr = np.asarray(existing_embs, dtype="float32")
    if arr.ndim == 1:
        arr = arr[None, :]
    if len(arr) == 0:
        return True, 1.0
    q = np.asarray(new_emb, dtype="float32")
    centroid = arr.mean(axis=0)
    c_norm = float(np.linalg.norm(centroid))
    sim = float(q @ (centroid / max(c_norm, 1e-8)))
    return sim >= float(min_similarity), sim


def best_gallery_match(query_emb, templates):
    """Cari kandidat paling mirip di seluruh template terdaftar -> (user_id, name, score)."""
    best_uid, best_name, best_s = None, None, -1.0
    for uid, entry in templates.items():
        s = match_score(query_emb, entry["embeddings"])
        if s > best_s:
            best_uid, best_name, best_s = int(uid), entry.get("name") or f"User {uid}", s
    return best_uid, best_name, float(best_s)


def verify_claim(query_emb, user_id, templates, threshold, margin=CROSS_IDENTITY_MARGIN):
    """Verifikasi 1:1 terhadap user_id + Cross-Identity Guard.
    Cocok HANYA jika:
      1) skor ke user_id >= threshold, DAN
      2) tidak ada akun lain yang skornya >= max(threshold, score + margin)."""
    uid = int(user_id)
    entry = templates.get(uid)
    if entry is None:
        return {
            "matched": False,
            "score": 0.0,
            "predicted_uid": None,
            "predicted_name": None,
            "predicted_score": 0.0,
            "cross_identity": False,
        }
    score = match_score(query_emb, entry["embeddings"])
    pred_uid, pred_name, pred_score = best_gallery_match(query_emb, templates)
    cross = (
        pred_uid is not None
        and pred_uid != uid
        and pred_score >= max(float(threshold), score + float(margin))
    )
    matched = (score >= float(threshold)) and not cross
    return {
        "matched": bool(matched),
        "score": float(score),
        "predicted_uid": pred_uid,
        "predicted_name": pred_name,
        "predicted_score": float(pred_score),
        "cross_identity": bool(cross),
    }


def load_templates(path=None):
    """Return {int(user_id): {'name': str, 'embeddings': np.ndarray (N, D)}}."""
    p = Path(path) if path else TEMPLATES_PATH
    if not p.exists():
        return {}
    raw = json.loads(p.read_text(encoding="utf-8"))
    out = {}
    for k, v in raw.items():
        embs = np.asarray(v.get("embeddings", []), dtype="float32")
        if embs.ndim == 2 and len(embs) > 0:
            out[int(k)] = {"name": v.get("name", f"User {k}"), "embeddings": embs}
    return out


def save_templates(templates, path=None):
    p = Path(path) if path else TEMPLATES_PATH
    serializable = {
        str(int(uid)): {
            "name": entry.get("name", f"User {uid}"),
            "embeddings": np.asarray(entry["embeddings"], dtype="float32").tolist(),
        }
        for uid, entry in sorted(templates.items(), key=lambda kv: int(kv[0]))
        if len(entry.get("embeddings", [])) > 0
    }
    p.write_text(json.dumps(serializable), encoding="utf-8")


def append_template(user_id, person_name, emb, path=None):
    templates = load_templates(path)
    uid = int(user_id)
    emb_row = np.asarray(emb, dtype="float32").reshape(1, -1)
    if uid in templates:
        templates[uid]["embeddings"] = np.vstack([templates[uid]["embeddings"], emb_row])
        if person_name:
            templates[uid]["name"] = person_name
    else:
        templates[uid] = {"name": person_name or f"User {uid}", "embeddings": emb_row}
    save_templates(templates, path)
    return len(templates[uid]["embeddings"])


def remove_templates(user_id, path=None):
    templates = load_templates(path)
    uid = int(user_id)
    if uid in templates:
        del templates[uid]
        save_templates(templates, path)
        return True
    return False
