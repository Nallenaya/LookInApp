"""Catat semua foto di dataset/processed ke tabel face_photos (MySQL)
DAN bangun template embedding Full DeepFace (saved_model/templates_deepface_<model>.json).
Nama folder WAJIB <user_id>_<nama>. user_id = id akun di tabel users.
python enroll_from_folder.py"""
import argparse

import numpy as np

from config import DEEPFACE_MODEL, DEEPFACE_MODELS, PROC_DIR, templates_path_for
from database import add_photo, list_users
from face_utils import list_dataset, load_images, parse_folder
from matching import save_templates
from model import compute_embeddings_batch, load_active_embedder

POSE_MAP = {
    "depan": "front", "front": "front",
    "kiri": "left", "left": "left",
    "kanan": "right", "right": "right",
    "menunduk": "down", "down": "down",
    "mengadah": "up", "up": "up",
}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--data", default=str(PROC_DIR))
    ap.add_argument("--model-name", default=DEEPFACE_MODEL, choices=list(DEEPFACE_MODELS))
    ap.add_argument("--no-templates", action="store_true", help="hanya catat DB, tanpa hitung template embedding")
    args = ap.parse_args()

    ds = list_dataset(args.data)
    db_ok = True
    for folder, files in ds.items():
        uid, name = parse_folder(folder)
        if uid is None:
            print(f"[SKIP] '{folder}' bukan format <user_id>_<nama>")
            continue
        new = 0
        if db_ok:
            try:
                for f in files:
                    pose = POSE_MAP.get(f.name.split("_")[0].lower(), "other")
                    new += add_photo(uid, name, pose, f"{folder}/{f.name}", 0.0, "dataset")
            except Exception as exc:
                print(f"[WARN] MySQL tidak terhubung ({exc}). Lewati pencatatan DB.")
                db_ok = False
        print(f"[OK] user_id={uid:<3} {name:15s} {len(files)} foto ({new} baru dicatat di DB)")

    if db_ok:
        try:
            print("\nRingkasan di database (face_photos):")
            for uid, name, n in list_users():
                print(f"  user_id={uid:<3} {name:15s} {n} foto")
        except Exception:
            pass

    if not args.no_templates:
        tpl_path = templates_path_for(args.model_name)
        print(f"\n[INFO] Membangun template DeepFace ({args.model_name}) ke {tpl_path.name}...")
        embedder = load_active_embedder(args.model_name)
        templates = {}
        for folder, files in ds.items():
            uid, name = parse_folder(folder)
            if uid is None:
                continue
            imgs = load_images(files)
            embs = compute_embeddings_batch(embedder, imgs)
            if len(embs) == 0:
                continue
            if uid in templates:
                templates[uid]["embeddings"] = np.vstack([templates[uid]["embeddings"], embs])
            else:
                templates[uid] = {"name": name, "embeddings": embs}
        save_templates(templates, tpl_path)
        print(f"[OK] {len(templates)} identitas tersimpan ke {tpl_path}")


if __name__ == "__main__":
    main()
