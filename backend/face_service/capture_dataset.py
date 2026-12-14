"""Ambil foto dataset lewat webcam (non-mirror by default).
Contoh: python capture_dataset.py --name 5_Andi
Tombol: SPASI = simpan | 1=depan 2=kiri 3=kanan 4=menunduk 5=mengadah 6=variasi | M = balik kamera | ESC = selesai
Format nama folder WAJIB: <user_id>_<nama>, mis. 1_Lintang, 5_Andi"""
import argparse
import time

import cv2

from config import RAW_DIR
from face_utils import write_image
from webcam_ui import draw_webcam_overlay, open_camera

POSES = {
    ord("1"): "depan",
    ord("2"): "kiri",
    ord("3"): "kanan",
    ord("4"): "menunduk",
    ord("5"): "mengadah",
    ord("6"): "variasi",
}

ap = argparse.ArgumentParser()
ap.add_argument("--name", required=True, help="format <user_id>_<nama>")
ap.add_argument("--cam", type=int, default=0)
ap.add_argument("--flip", action="store_true", help="balik horizontal jika driver kamera membalik gambar")
args = ap.parse_args()

out = RAW_DIR / args.name
out.mkdir(parents=True, exist_ok=True)
WIN_NAME = "Capture dataset"
cap = open_camera(args.cam)
pose, n = "depan", len(list(out.glob("*.jpg")))
flip_cam = args.flip

try:
    while True:
        ok, frame = cap.read()
        if not ok:
            break
        if flip_cam:
            frame = cv2.flip(frame, 1)
        view = draw_webcam_overlay(
            frame,
            header=f"Capture Dataset: {args.name} | Pose: {pose.upper()} | Tersimpan: {n}",
            footer="SPASI simpan | 1 depan 2 kiri 3 kanan 4 menunduk 5 mengadah 6 variasi | M balik | ESC/Q keluar",
        )
        cv2.imshow(WIN_NAME, view)
        k = cv2.waitKey(1) & 0xFF
        if k in (27, ord("q"), ord("Q")) or cv2.getWindowProperty(WIN_NAME, cv2.WND_PROP_VISIBLE) < 1:
            break
        if k in (ord("m"), ord("M")):
            flip_cam = not flip_cam
        elif k in POSES:
            pose = POSES[k]
        elif k == 32:
            write_image(out / f"{pose}_{int(time.time() * 1000)}.jpg", frame)
            n += 1
finally:
    cap.release()
    cv2.destroyAllWindows()
print(f"[OK] {n} foto di {out}")
