"""Laporan lengkap akurasi & identitas model Full DeepFace + riwayat DB.
Jalankan:
  python model_report.py
  python model_report.py --no-plot
  python model_report.py --models Facenet512 ArcFace"""
import argparse
import json
import time
from datetime import datetime
from pathlib import Path

import matplotlib
import numpy as np
from sklearn.metrics import classification_report, confusion_matrix, roc_auc_score, roc_curve

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402

from config import (DEEPFACE_MODEL, DEEPFACE_MODELS, PROC_DIR, REPORT_DIR,
                    fallback_threshold_for, templates_path_for,
                    threshold_path_for)
from face_utils import list_dataset, load_images, parse_folder
from matching import load_templates, match_score
from model import (compute_embeddings_batch, find_weights_files,
                   load_active_embedder, model_fingerprint)


def _compute_eer_and_auc(labels, scores):
    if len(np.unique(labels)) < 2:
        return None, None, None
    auc = float(roc_auc_score(labels, scores))
    fpr, tpr, thr = roc_curve(labels, scores)
    fnr = 1.0 - tpr
    idx = int(np.nanargmin(np.abs(fpr - fnr)))
    eer = float((fpr[idx] + fnr[idx]) / 2.0)
    eer_thr = float(thr[idx]) if np.isfinite(thr[idx]) else None
    return auc, eer, eer_thr


def _identities_from_dataset(ds):
    by_uid = {}
    for folder, files in ds.items():
        uid, name = parse_folder(folder)
        if uid is not None:
            entry = by_uid.setdefault(uid, {"name": name, "folders": [], "files": []})
            entry["folders"].append(folder)
            entry["files"].extend(files)
    return [(uid, by_uid[uid]["name"], f"{uid}_{by_uid[uid]['name']}", by_uid[uid]["files"])
            for uid in sorted(by_uid)]


def _print_confusion(classes, cm):
    w = max(12, max((len(c) for c in classes), default=10) + 2)
    header = " " * w + " ".join(f"{c[:10]:>10s}" for c in classes)
    print("  Confusion Matrix (baris=sebenarnya, kolom=prediksi):")
    print("   ", header)
    for i, c in enumerate(classes):
        row = " ".join(f"{cm[i, j]:>10d}" for j in range(len(classes)))
        print(f"    {c[:w-1]:<{w}s}{row}")


def _eval_embedding_loo(embs, y, classes, threshold):
    """Evaluasi Leave-One-Out pada dataset: tiap foto diuji melawan sisa foto semua kelas."""
    C = len(classes)
    preds = []
    labels_1v1, scores_1v1 = [], []
    by_class = {c: np.where(y == c)[0] for c in range(C)}

    for i in range(len(y)):
        q = embs[i]
        cls_scores = []
        for c in range(C):
            pool = [j for j in by_class[c] if j != i]
            s = match_score(q, embs[pool]) if pool else 0.0
            cls_scores.append(s)
            labels_1v1.append(int(c == y[i]))
            scores_1v1.append(s)
        preds.append(int(np.argmax(cls_scores)))

    preds = np.array(preds)
    labels_1v1 = np.array(labels_1v1)
    scores_1v1 = np.array(scores_1v1)
    acc = float((preds == y).mean()) if len(y) else 0.0
    gen = scores_1v1[labels_1v1 == 1]
    imp = scores_1v1[labels_1v1 == 0]
    frr = float((gen < threshold).mean()) if len(gen) else None
    far = float((imp >= threshold).mean()) if len(imp) else None
    auc, eer, eer_thr = _compute_eer_and_auc(labels_1v1, scores_1v1)
    rep = classification_report(y, preds, labels=list(range(C)), target_names=classes,
                                zero_division=0, output_dict=True)
    cm = confusion_matrix(y, preds, labels=list(range(C)))
    return {
        "accuracy": acc, "auc": auc, "eer": eer, "eer_threshold": eer_thr,
        "frr": frr, "far": far,
        "genuine_min": float(gen.min()) if len(gen) else None,
        "genuine_mean": float(gen.mean()) if len(gen) else None,
        "impostor_max": float(imp.max()) if len(imp) else None,
        "impostor_mean": float(imp.mean()) if len(imp) else None,
        "report_dict": rep, "cm": cm, "preds": preds,
    }


def _describe_deepface_models(model_names):
    """Kumpulkan metadata model DeepFace yang dipilih/tersedia."""
    entries = []
    for name in model_names:
        wfs = find_weights_files(name)
        size_mb = sum(f.stat().st_size for f in wfs if f.exists()) / (1024 * 1024)
        mtime = (
            datetime.fromtimestamp(wfs[0].stat().st_mtime).strftime("%Y-%m-%d %H:%M:%S")
            if wfs and wfs[0].exists() else "belum diunduh"
        )
        tpl_p = templates_path_for(name)
        identities = []
        if tpl_p.exists():
            tpl = load_templates(tpl_p)
            identities = [f"[{uid}] {v['name']} ({len(v['embeddings'])} tpl)"
                          for uid, v in sorted(tpl.items())]
        thr_p = threshold_path_for(name)
        thr = (
            float(json.loads(thr_p.read_text(encoding="utf-8"))["threshold"])
            if thr_p.exists() else fallback_threshold_for(name)
        )
        entries.append({
            "name": f"DeepFace ({name})",
            "model_name": name,
            "arch": f"DeepFace {name} (Pretrained + L2 Cosine)",
            "weights_file": ", ".join(f.name for f in wfs) if wfs else "(auto-download)",
            "size_mb": size_mb,
            "mtime": mtime,
            "version": model_fingerprint(name),
            "threshold": thr,
            "identities": identities,
        })
    return entries


def _print_db_models():
    print("\n=== RIWAYAT IDENTITAS MODEL DI DATABASE (face_models) ===")
    try:
        from database import _run
        rows = _run(
            "SELECT id, model_version, arch, num_classes, label_map, val_acc, test_acc, threshold, created_at "
            "FROM face_models ORDER BY id DESC LIMIT 10",
            fetch=True,
        )
        if not rows:
            print("  (Tabel face_models masih kosong)")
            return
        for mid, ver, arch, ncls, lm_raw, vacc, tacc, thr, ts in rows:
            try:
                lm = json.loads(lm_raw)
                names = [f"{u}:{n}" for u, n in zip(lm.get("user_ids", []), lm.get("names", []))]
                id_str = ", ".join(names)
            except Exception:
                id_str = "-"
            va = "-" if vacc is None else f"{vacc:.3f}"
            ta = "-" if tacc is None else f"{tacc:.3f}"
            th = "-" if thr is None else f"{thr:.3f}"
            print(f"  #{mid:<2d} | {ver:<32s} | {arch:<25s} | {ncls} kelas | val={va} test={ta} thr={th} | {ts}")
            print(f"       Identitas: {id_str}")
    except Exception as exc:
        print(f"  [WARN] MySQL tidak terhubung ({exc}). Riwayat DB dilewati.")


def _eval_deepface_entry(entry, x_all, y_all, classes_all):
    mdl = load_active_embedder(entry["model_name"])
    t0 = time.perf_counter()
    embs = compute_embeddings_batch(mdl, x_all)
    ms = ((time.perf_counter() - t0) * 1000.0) / max(len(x_all), 1)
    res = _eval_embedding_loo(embs, y_all, classes_all, entry["threshold"])
    res["ms_per_img"] = ms
    res["classes_eval"] = classes_all
    res["num_eval_photos"] = len(y_all)
    res["missing_classes"] = []
    return res


def _save_plot(summaries):
    valid = [s for s in summaries if s.get("accuracy") is not None]
    if not valid:
        return None
    names = [s["name"] for s in valid]
    accs = [s["accuracy"] * 100.0 for s in valid]
    aucs = [(s["auc"] or 0.0) * 100.0 for s in valid]
    mss = [s["ms_per_img"] for s in valid]

    fig, ax = plt.subplots(1, 2, figsize=(11, 4.2))
    x = np.arange(len(names))
    w = 0.36
    ax[0].bar(x - w / 2, accs, w, label="Akurasi (%)", color="#22c55e")
    ax[0].bar(x + w / 2, aucs, w, label="ROC-AUC (%)", color="#3b82f6")
    ax[0].set_ylim(0, 108)
    ax[0].set_xticks(x)
    ax[0].set_xticklabels(names, rotation=15, ha="right", fontsize=8)
    ax[0].set_title("Akurasi & ROC-AUC Model DeepFace")
    ax[0].legend()
    for i, v in enumerate(accs):
        ax[0].text(i - w / 2, v + 1.5, f"{v:.1f}%", ha="center", fontsize=8)

    ax[1].bar(x, mss, 0.45, color="#f59e0b")
    ax[1].set_xticks(x)
    ax[1].set_xticklabels(names, rotation=15, ha="right", fontsize=8)
    ax[1].set_title("Kecepatan Inferensi (ms / foto)")
    for i, v in enumerate(mss):
        ax[1].text(i, v + max(mss) * 0.02, f"{v:.1f}ms", ha="center", fontsize=8)

    plt.tight_layout()
    out_png = REPORT_DIR / "model_accuracy_comparison.png"
    plt.savefig(out_png, dpi=150)
    plt.close(fig)
    return out_png


def main():
    ap = argparse.ArgumentParser(description="Laporan akurasi & identitas model Full DeepFace")
    ap.add_argument("--data", default=str(PROC_DIR))
    ap.add_argument("--models", nargs="+", default=[DEEPFACE_MODEL], choices=list(DEEPFACE_MODELS),
                    help="daftar model DeepFace yang dievaluasi (default: model aktif)")
    ap.add_argument("--no-plot", action="store_true")
    ap.add_argument("--save-json", default=str(REPORT_DIR / "model_accuracy_report.json"))
    args = ap.parse_args()

    entries = _describe_deepface_models(args.models)
    ds = list_dataset(args.data)
    ds_items = _identities_from_dataset(ds)
    if not ds_items:
        raise SystemExit(f"Dataset kosong di {args.data}")

    classes_all = [folder for _, _, folder, _ in ds_items]
    x_list, y_list = [], []
    for idx, (_, _, _, files) in enumerate(ds_items):
        arr = load_images(files)
        x_list.append(arr)
        y_list.extend([idx] * len(arr))
    x_all = np.concatenate(x_list, axis=0)
    y_all = np.array(y_list, dtype="int32")

    print("=" * 88)
    print(f"DATASET AKTIF ({args.data}): {len(ds_items)} identitas, total {len(y_all)} foto")
    for uid, name, folder, files in ds_items:
        print(f"  - ID {uid:<3d} | {name:<15s} | label={folder:<20s} | {len(files)} foto")

    print("\n=== IDENTITAS MODEL DEEPFACE AKTIF ===")
    for e in entries:
        print(f"  * {e['name']} ({e['size_mb']:.2f} MB | {e['mtime']} | {e['weights_file']})")
        print(f"    Arsitektur : {e['arch']}")
        print(f"    Versi/Hash : {e['version']} | Threshold: {e['threshold']:.3f}")
        print(f"    Template   : {', '.join(e['identities']) if e['identities'] else '(belum dibangun)'}")

    _print_db_models()

    summaries = []
    print("\n" + "=" * 88)
    print("HASIL EVALUASI AKURASI DETAIL DEEPFACE")
    print("=" * 88)
    for e in entries:
        print(f"\n>>> [{e['name']}]  {e['arch']}")
        res = _eval_deepface_entry(e, x_all, y_all, classes_all)

        auc_s = "-" if res["auc"] is None else f"{res['auc']:.4f}"
        eer_s = "-" if res["eer"] is None else f"{res['eer']*100:.2f}%"
        frr_s = "-" if res["frr"] is None else f"{res['frr']*100:.2f}%"
        far_s = "-" if res["far"] is None else f"{res['far']*100:.2f}%"
        print(f"  Foto dievaluasi : {res['num_eval_photos']} foto | Kecepatan: {res['ms_per_img']:.1f} ms/foto")
        print(f"  Akurasi         : {res['accuracy']*100:.2f}% | ROC-AUC: {auc_s} | EER: {eer_s}")
        print(f"  FRR (ditolak)   : {frr_s} | FAR (lolos): {far_s} (pada threshold {e['threshold']:.3f})")
        if res["genuine_mean"] is not None:
            print(f"  Skor Genuine    : min={res['genuine_min']:.3f}, mean={res['genuine_mean']:.3f}")
        if res["impostor_mean"] is not None:
            print(f"  Skor Impostor   : max={res['impostor_max']:.3f}, mean={res['impostor_mean']:.3f}")

        print("  Akurasi per Identitas:")
        rep = res["report_dict"]
        for cname in res["classes_eval"]:
            m = rep.get(cname, {})
            print(f"    - {cname:<18s} prec={m.get('precision', 0):.3f}  "
                  f"rec={m.get('recall', 0):.3f}  f1={m.get('f1-score', 0):.3f}  "
                  f"foto={int(m.get('support', 0))}")
        _print_confusion(res["classes_eval"], res["cm"])

        summaries.append({
            "name": e["name"], "arch": e["arch"], "version": e["version"],
            "identities": e["identities"], "num_eval_photos": res["num_eval_photos"],
            "accuracy": res["accuracy"], "auc": res["auc"], "eer": res["eer"],
            "eer_threshold": res["eer_threshold"], "frr": res["frr"], "far": res["far"],
            "threshold": e["threshold"], "ms_per_img": res["ms_per_img"],
            "missing_classes": res["missing_classes"],
        })

    print("\n" + "=" * 88)
    print("RINGKASAN PERBANDINGAN MODEL DEEPFACE")
    print("=" * 88)
    print(f"{'Model':<32s} {'Akurasi':>8s} {'AUC':>7s} {'FRR':>7s} {'FAR':>7s} {'ms/img':>8s}  {'Template'}")
    print("-" * 88)
    for s in summaries:
        acc = f"{s['accuracy']*100:.1f}%"
        auc = "-" if s["auc"] is None else f"{s['auc']:.3f}"
        frr = "-" if s["frr"] is None else f"{s['frr']*100:.1f}%"
        far = "-" if s["far"] is None else f"{s['far']*100:.1f}%"
        print(f"{s['name']:<32s} {acc:>8s} {auc:>7s} {frr:>7s} {far:>7s} {s['ms_per_img']:>7.1f}  {len(s['identities'])} item")

    out_json = Path(args.save_json)
    out_json.parent.mkdir(parents=True, exist_ok=True)
    out_json.write_text(json.dumps(summaries, indent=2), encoding="utf-8")
    print(f"\n[OK] Laporan JSON: {out_json}")
    if not args.no_plot:
        png = _save_plot(summaries)
        if png:
            print(f"[OK] Grafik perbandingan: {png}")


if __name__ == "__main__":
    main()
