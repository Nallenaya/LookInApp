"""Sinkronisasi template embedding & kalibrasi threshold Full DeepFace.
DeepFace memakai model pretrained (Facenet512, ArcFace, dll) sehingga tidak perlu
training bobot dari nol. Skrip ini mengekstrak ulang seluruh template dari dataset/processed,
mengkalibrasi threshold optimal (Leave-One-Out), dan mencatatnya ke MySQL (face_models).

Contoh:
  python train.py
  python train.py --model-name Facenet512"""
import argparse
import json

import numpy as np

from config import (DEEPFACE_MODEL, DEEPFACE_MODELS, PROC_DIR,
                    fallback_threshold_for, label_map_path_for,
                    templates_path_for)
from evaluate import evaluate_deepface
from face_utils import list_dataset, load_images, parse_folder
from matching import save_templates
from model import compute_embeddings_batch, load_active_embedder, model_fingerprint


def main():
    ap = argparse.ArgumentParser(description="Bangun template & kalibrasi threshold Full DeepFace")
    ap.add_argument("--data", default=str(PROC_DIR))
    ap.add_argument("--model-name", default=DEEPFACE_MODEL, choices=list(DEEPFACE_MODELS))
    ap.add_argument("--target-far", type=float, default=0.01)
    ap.add_argument("--min-threshold", type=float, default=None)
    # Argumen kompatibilitas dengan pemanggil lama (diabaikan oleh DeepFace pretrained)
    ap.add_argument("--holdout", type=int, default=0, help=argparse.SUPPRESS)
    ap.add_argument("--tag", default=None, help=argparse.SUPPRESS)
    args = ap.parse_args()

    ds = list_dataset(args.data)
    if len(ds) < 2:
        raise SystemExit("Butuh minimal 2 orang di dataset/processed. Jalankan prepare_dataset.py dulu.")

    bad = [f for f in ds if parse_folder(f)[0] is None]
    if bad:
        raise SystemExit(f"Nama folder harus <user_id>_<nama>. Yang salah: {bad}")

    print(f"[INFO] Memuat model DeepFace: {args.model_name}")
    embedder = load_active_embedder(args.model_name)

    templates = {}
    for folder, files in ds.items():
        uid, name = parse_folder(folder)
        if uid is None:
            continue
        imgs = load_images(files)
        if len(imgs) == 0:
            continue
        embs = compute_embeddings_batch(embedder, imgs)
        if uid in templates:
            templates[uid]["embeddings"] = np.vstack([templates[uid]["embeddings"], embs])
        else:
            templates[uid] = {"name": name, "embeddings": embs}

    tpl_path = templates_path_for(args.model_name)
    save_templates(templates, tpl_path)
    print(f"[OK] Template DeepFace ({len(templates)} identitas) -> {tpl_path}")

    uids = sorted(templates.keys())
    label_map = {
        "classes": [f"{u}_{templates[u]['name']}" for u in uids],
        "user_ids": uids,
        "names": [templates[u]["name"] for u in uids],
    }
    lm_path = label_map_path_for(args.model_name)
    lm_path.write_text(json.dumps(label_map, indent=1), encoding="utf-8")

    min_thr = args.min_threshold if args.min_threshold is not None else max(
        0.30, fallback_threshold_for(args.model_name) - 0.10
    )
    res = evaluate_deepface(
        data_dir=args.data,
        model_name=args.model_name,
        target_far=args.target_far,
        min_thr=min_thr,
        save_thr=True,
        embedder=embedder,
    )

    try:
        from database import register_model
        arch = f"deepface-{args.model_name.lower()}"
        register_model(
            model_fingerprint(args.model_name),
            arch,
            label_map,
            res["accuracy"],
            res["accuracy"],
            res["threshold"],
        )
        print("[OK] Versi model DeepFace dicatat di tabel face_models.")
    except Exception as exc:  # noqa
        print("[WARN] Gagal mencatat ke MySQL (template tetap tersimpan):", exc)


if __name__ == "__main__":
    main()
