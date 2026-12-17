"""Deteksi + alignment + crop + cek kualitas semua foto di dataset/raw -> dataset/processed
menggunakan detektor Full DeepFace.
python prepare_dataset.py"""
import argparse
from pathlib import Path

from config import DEEPFACE_DETECTOR, DEEPFACE_DETECTORS, IMG_EXTS, PROC_DIR, RAW_DIR
from face_utils import FaceDetector, extract_face, read_image, write_image

ap = argparse.ArgumentParser()
ap.add_argument("--src", default=str(RAW_DIR))
ap.add_argument("--dst", default=str(PROC_DIR))
ap.add_argument("--detector", default=DEEPFACE_DETECTOR, choices=list(DEEPFACE_DETECTORS))
args = ap.parse_args()

det = FaceDetector(args.detector, fallback_backend="mtcnn")
src, dst = Path(args.src), Path(args.dst)
rejected, summary = [], {}

for pdir in sorted(p for p in src.iterdir() if p.is_dir()):
    (dst / pdir.name).mkdir(parents=True, exist_ok=True)
    ok_n = tot = 0
    for f in sorted(pdir.iterdir()):
        if f.suffix.lower() not in IMG_EXTS:
            continue
        tot += 1
        bgr = read_image(f)
        if bgr is None:
            rejected.append((pdir.name, f.name, "FILE_RUSAK"))
            continue
        face, reason, _ = extract_face(det, bgr)
        if face is None:
            rejected.append((pdir.name, f.name, reason))
            continue
        write_image(dst / pdir.name / (f.stem + ".jpg"), face[:, :, ::-1])  # RGB->BGR
        ok_n += 1
    summary[pdir.name] = (ok_n, tot)

print("\n=== RINGKASAN (lolos / total) ===")
for k, (a, b) in summary.items():
    flag = "  <-- kurang, tambah foto!" if a < 15 else ""
    print(f"{k:25s} {a:3d} / {b:3d}{flag}")
if rejected:
    print("\n=== DITOLAK ===")
    for p, f, r in rejected:
        print(f"{p}/{f}: {r}")
