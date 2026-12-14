"""Pencocokan embedding DeepFace (cosine similarity) & penyimpanan template wajah.
Dipakai bersama oleh evaluate.py, enroll_from_folder.py, verify_webcam.py, dan api.py."""
import json
from pathlib import Path

import numpy as np

from config import TEMPLATES_PATH


def cosine_sim(a, b):
    """Cosine similarity antara vektor/matriks yang sudah L2-normalized."""
    return np.asarray(a, dtype="float32") @ np.asarray(b, dtype="float32").T


def match_score(query_emb, user_embs, top_k=3):
    """Skor kecocokan 1:1 untuk satu user (rata-rata top-k similarity tertinggi).
    Mengakomodasi variasi pose/pencahayaan antar foto dataset dan kamera live."""
    arr = np.asarray(user_embs, dtype="float32")
    if arr.ndim == 1:
        arr = arr[None, :]
    if len(arr) == 0:
        return 0.0
    sims = np.sort(arr @ np.asarray(query_emb, dtype="float32"))[::-1]
    effective_k = 2 if len(arr) <= 6 else top_k
    k = min(effective_k, len(sims))
    return float(sims[:k].mean())


def best_gallery_match(query_emb, templates):
    """Cari kandidat paling mirip di seluruh template terdaftar -> (user_id, name, score)."""
    best_uid, best_name, best_s = None, None, -1.0
    for uid, entry in templates.items():
        s = match_score(query_emb, entry["embeddings"])
        if s > best_s:
            best_uid, best_name, best_s = int(uid), entry.get("name") or f"User {uid}", s
    return best_uid, best_name, float(best_s)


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
