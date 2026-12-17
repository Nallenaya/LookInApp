"""Evaluasi model Full DeepFace (Leave-One-Out) & kalibrasi threshold cosine similarity.
  python evaluate.py --save-threshold
  python evaluate.py --model-name ArcFace --save-threshold"""
import argparse
import json

import matplotlib
import numpy as np
from sklearn.metrics import classification_report, confusion_matrix, roc_auc_score, roc_curve

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402

from config import (DEEPFACE_MODEL, DEEPFACE_MODELS, PROC_DIR, REPORT_DIR,
                    _slug, fallback_threshold_for, threshold_path_for)
from face_utils import list_dataset, load_images, parse_folder
from matching import match_score
from model import compute_embeddings_batch, load_active_embedder


def evaluate_deepface(
    data_dir=PROC_DIR,
    model_name=DEEPFACE_MODEL,
    target_far=0.01,
    min_thr=None,
    save_thr=False,
    embedder=None,
):
    ds = list_dataset(data_dir)
    by_uid = {}
    for folder, files in ds.items():
        uid, name = parse_folder(folder)
        if uid is not None:
            by_uid.setdefault(uid, {"name": name, "files": []})["files"].extend(files)
    if len(by_uid) < 2:
        raise SystemExit("Butuh minimal 2 identitas di dataset/processed.")

    if embedder is None:
        embedder = load_active_embedder(model_name)

    uids = sorted(by_uid.keys())
    classes = [f"{u}_{by_uid[u]['name']}" for u in uids]
    embs_list, ys_list = [], []
    for ci, uid in enumerate(uids):
        imgs = load_images(by_uid[uid]["files"])
        embs = compute_embeddings_batch(embedder, imgs)
        if len(embs) == 0:
            continue
        embs_list.append(embs)
        ys_list.extend([ci] * len(embs))

    embs = np.concatenate(embs_list, axis=0)
    ys = np.array(ys_list, dtype="int32")

    C = len(uids)
    by_cls = {c: np.where(ys == c)[0] for c in range(C)}
    preds, labels, scores = [], [], []
    for i in range(len(embs)):
        row = []
        for c in range(C):
            pool = [j for j in by_cls[c] if j != i]
            s = match_score(embs[i], embs[pool]) if pool else 0.0
            row.append(s)
            labels.append(int(c == ys[i]))
            scores.append(s)
        preds.append(int(np.argmax(row)))

    preds = np.array(preds)
    labels_arr = np.array(labels)
    scores_arr = np.array(scores)
    acc = float((preds == ys).mean()) if len(ys) else 0.0
    auc = float(roc_auc_score(labels_arr, scores_arr)) if len(np.unique(labels_arr)) > 1 else None

    print(f"\n=== EVALUASI DeepFace ({model_name}) - {C} identitas, {len(ys)} foto ===")
    print(f"Akurasi identifikasi (Leave-One-Out): {acc * 100:.2f}% | ROC-AUC: {auc:.4f}" if auc else f"Akurasi: {acc * 100:.2f}%")
    print(classification_report(ys, preds, labels=list(range(C)), target_names=classes, zero_division=0))

    fb = fallback_threshold_for(model_name)
    if min_thr is None:
        min_thr = max(0.30, fb - 0.12)

    fpr, tpr, thr = roc_curve(labels_arr, scores_arr)
    fnr = 1.0 - tpr
    eer_idx = int(np.nanargmin(np.abs(fpr - fnr)))
    eer = float((fpr[eer_idx] + fnr[eer_idx]) / 2.0)

    ok = np.where((fpr <= target_far) & np.isfinite(thr))[0]
    thr_roc = float(thr[ok[-1]]) if len(ok) else fb
    threshold = min(0.90, max(thr_roc, float(min_thr)))

    gen, imp = scores_arr[labels_arr == 1], scores_arr[labels_arr == 0]
    frr = float((gen < threshold).mean()) if len(gen) else 0.0
    far = float((imp >= threshold).mean()) if len(imp) else 0.0

    print(f"\n=== SIMULASI PRESENSI 1:1 DeepFace {model_name} (threshold cosine = {threshold:.3f}) ===")
    print(f"Genuine  min={gen.min():.3f}  mean={gen.mean():.3f}")
    print(f"Impostor max={imp.max():.3f}  mean={imp.mean():.3f}")
    print(f"EER                           : {eer * 100:.2f}%")
    print(f"FRR (karyawan asli ditolak)   : {frr:.4f}")
    print(f"FAR (orang lain lolos)        : {far:.4f}")

    cm = confusion_matrix(ys, preds, labels=list(range(C)))
    fig, ax = plt.subplots(figsize=(6.5, 5.5))
    ax.imshow(cm, cmap="Blues")
    ax.set(xticks=range(C), yticks=range(C), xlabel="Prediksi", ylabel="Sebenarnya",
           title=f"Confusion matrix (DeepFace - {model_name})")
    ax.set_xticklabels(classes, rotation=45, ha="right")
    ax.set_yticklabels(classes)
    for i in range(C):
        for j in range(C):
            ax.text(j, i, cm[i, j], ha="center", va="center",
                    color="red" if i != j and cm[i, j] else "black")
    plt.tight_layout()
    cm_path = REPORT_DIR / f"confusion_deepface_{_slug(model_name)}.png"
    plt.savefig(cm_path, dpi=150)
    plt.close(fig)
    print(f"[OK] Confusion matrix: {cm_path}")

    if save_thr:
        out_thr = threshold_path_for(model_name)
        out_thr.write_text(json.dumps({
            "model_name": model_name,
            "threshold": round(threshold, 4),
            "metric": f"deepface_{_slug(model_name)}_cosine_centroid_median",
            "target_far": target_far,
            "min_threshold": float(min_thr),
            "accuracy": round(acc, 4),
            "roc_auc": None if auc is None else round(auc, 4),
            "eer": round(eer, 4),
            "from_tag": "deepface_loo",
        }, indent=2), encoding="utf-8")
        print(f"[OK] Threshold {threshold:.3f} disimpan ke {out_thr.name}")

    return {
        "model_name": model_name,
        "accuracy": acc,
        "auc": auc,
        "eer": eer,
        "frr": frr,
        "far": far,
        "threshold": threshold,
        "confusion_path": str(cm_path),
    }


def main():
    ap = argparse.ArgumentParser(description="Evaluasi Full DeepFace & kalibrasi threshold")
    ap.add_argument("--model-name", default=DEEPFACE_MODEL, choices=list(DEEPFACE_MODELS))
    ap.add_argument("--data", default=str(PROC_DIR))
    ap.add_argument("--target-far", type=float, default=0.01)
    ap.add_argument("--min-threshold", type=float, default=None)
    ap.add_argument("--save-threshold", action="store_true")
    args = ap.parse_args()

    evaluate_deepface(
        data_dir=args.data,
        model_name=args.model_name,
        target_far=args.target_far,
        min_thr=args.min_threshold,
        save_thr=args.save_threshold,
    )


if __name__ == "__main__":
    main()
