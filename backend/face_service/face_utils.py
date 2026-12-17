"""Deteksi wajah, alignment, crop, cek kualitas (Full DeepFace), dan loader dataset."""
import re
from pathlib import Path

import cv2
import numpy as np
from deepface import DeepFace
from deepface.modules import modeling

from config import (DEEPFACE_ALIGN, DEEPFACE_DETECTOR, IMG_EXTS, IMG_SIZE,
                    MAX_BRIGHT, MIN_BLUR, MIN_BRIGHT, MIN_FACE_PX)


# ---------- I/O aman untuk path Windows / nama non-ASCII ----------
def read_image(path):
    data = np.fromfile(str(path), dtype=np.uint8)
    return cv2.imdecode(data, cv2.IMREAD_COLOR)  # BGR atau None


def write_image(path, bgr):
    ok, buf = cv2.imencode(Path(path).suffix or ".jpg", bgr)
    if ok:
        buf.tofile(str(path))
    return ok


# ---------- Detektor wajah berbasis DeepFace ----------
class FaceDetector:
    """Detektor + eye-alignment wajah menggunakan DeepFace.extract_faces."""

    def __init__(
        self,
        prefer=DEEPFACE_DETECTOR,
        align=DEEPFACE_ALIGN,
        min_confidence=None,
        fallback_backend=None,
    ):
        self.kind = prefer
        self.align = align
        self.fallback_backend = fallback_backend if fallback_backend != prefer else None
        if min_confidence is None:
            self.min_confidence = 0.85 if self.kind in ("mtcnn", "retinaface") else (
                0.48 if self.kind == "yunet" else 0.25
            )
        else:
            self.min_confidence = float(min_confidence)
        # Preload backend detektor DeepFace ke cache singleton agar inferensi cepat
        modeling.build_model(task="face_detector", model_name=self.kind)
        if self.fallback_backend:
            modeling.build_model(task="face_detector", model_name=self.fallback_backend)
        fb_txt = f", fallback={self.fallback_backend}" if self.fallback_backend else ""
        print(f"[INFO] Detektor wajah DeepFace: {self.kind} (align={self.align}{fb_txt})")

    def _run_backend(self, img, scale, backend, min_conf):
        try:
            raw_faces = DeepFace.extract_faces(
                img_path=img,
                detector_backend=backend,
                enforce_detection=True,
                align=self.align,
                color_face="rgb",
                normalize_face=False,
            )
        except ValueError:
            return []
        except Exception as exc:
            print(f"[WARN] Deteksi DeepFace ({backend}) gagal: {exc}")
            return []

        results = []
        for item in raw_faces:
            area = item.get("facial_area") or {}
            bx = int(area.get("x", 0))
            by = int(area.get("y", 0))
            bw = int(area.get("w", 0))
            bh = int(area.get("h", 0))
            conf = item.get("confidence")
            if bw <= 0 or bh <= 0:
                continue
            if conf is not None and float(conf) < min_conf:
                continue
            face_rgb = np.asarray(item["face"])
            if face_rgb.dtype != np.uint8:
                if face_rgb.max() <= 1.0:
                    face_rgb = (face_rgb * 255.0).clip(0, 255).astype(np.uint8)
                else:
                    face_rgb = np.clip(face_rgb, 0, 255).astype(np.uint8)
            orig_box = (
                max(0, int(bx / scale)),
                max(0, int(by / scale)),
                max(1, int(bw / scale)),
                max(1, int(bh / scale)),
            )
            results.append({
                "box": orig_box,
                "face_rgb": face_rgb,
                "confidence": float(conf) if conf is not None else 1.0,
            })

        results.sort(key=lambda r: r["box"][2] * r["box"][3], reverse=True)
        return results

    def detect_faces(self, bgr):
        """Return list dict {'box': (x, y, w, h), 'face_rgb': uint8, 'confidence': float}, terbesar dulu."""
        if bgr is None or bgr.size == 0:
            return []
        h, w = bgr.shape[:2]
        scale = 1.0
        img = bgr
        max_dim = 480 if self.kind in ("opencv", "yunet") else 800
        if max(h, w) > max_dim:
            scale = float(max_dim) / max(h, w)
            img = cv2.resize(bgr, (int(w * scale), int(h * scale)))

        results = self._run_backend(img, scale, self.kind, self.min_confidence)
        if not results and self.fallback_backend:
            fb_conf = 0.85 if self.fallback_backend in ("mtcnn", "retinaface") else 0.35
            results = self._run_backend(img, scale, self.fallback_backend, fb_conf)
        return results

    def detect(self, bgr):
        """Return list (x, y, w, h), diurutkan dari wajah terbesar."""
        return [r["box"] for r in self.detect_faces(bgr)]


def crop_face(bgr, box, margin=0.0, size=IMG_SIZE):
    """Crop persegi di sekitar wajah (+margin) lalu resize. Return RGB uint8 atau None."""
    x, y, w, h = box
    cx, cy = x + w / 2, y + h / 2
    side = max(w, h) * (1 + margin)
    x1, y1 = int(max(cx - side / 2, 0)), int(max(cy - side / 2, 0))
    x2, y2 = int(min(cx + side / 2, bgr.shape[1])), int(min(cy + side / 2, bgr.shape[0]))
    if x2 <= x1 or y2 <= y1:
        return None
    face = cv2.resize(bgr[y1:y2, x1:x2], (size, size), interpolation=cv2.INTER_AREA)
    return cv2.cvtColor(face, cv2.COLOR_BGR2RGB)


def check_quality(face_rgb):
    gray = cv2.cvtColor(face_rgb, cv2.COLOR_RGB2GRAY)
    blur = float(cv2.Laplacian(gray, cv2.CV_64F).var())
    bright = float(gray.mean())
    if blur < MIN_BLUR:
        return False, "FOTO_BURAM", blur
    if bright < MIN_BRIGHT:
        return False, "TERLALU_GELAP", blur
    if bright > MAX_BRIGHT:
        return False, "TERLALU_TERANG", blur
    return True, "OK", blur


def extract_face_with_box(detector, bgr, faces=None):
    """Pipeline lengkap DeepFace: deteksi + alignment -> validasi -> resize -> cek kualitas.
    Return (box | None, face_rgb | None, kode_alasan, skor_kualitas)."""
    if faces is None:
        faces = detector.detect_faces(bgr)
    if not faces:
        return None, None, "WAJAH_TIDAK_TERDETEKSI", 0.0

    main_box = faces[0]["box"]
    if len(faces) > 1:
        b0, b1 = faces[0]["box"], faces[1]["box"]
        if b1[2] * b1[3] > 0.15 * b0[2] * b0[3]:
            return main_box, None, "LEBIH_DARI_SATU_WAJAH", 0.0
    if min(main_box[2], main_box[3]) < MIN_FACE_PX:
        return main_box, None, "WAJAH_TERLALU_KECIL", 0.0

    face_rgb = faces[0]["face_rgb"]
    if face_rgb is None or face_rgb.size == 0:
        return main_box, None, "WAJAH_TIDAK_TERDETEKSI", 0.0
    face = cv2.resize(face_rgb, (IMG_SIZE, IMG_SIZE), interpolation=cv2.INTER_AREA)

    ok, reason, q = check_quality(face)
    if not ok:
        return main_box, None, reason, q
    return main_box, face, "OK", q


def extract_face(detector, bgr):
    """Return (face_rgb | None, kode_alasan, skor_kualitas)."""
    _, face, reason, q = extract_face_with_box(detector, bgr)
    return face, reason, q


# ---------- Loader dataset: folder per orang ----------
def parse_folder(name):
    """'3_budi' -> (3, 'budi'); format salah -> (None, None)."""
    m = re.match(r"^(\d+)_(.+)$", name)
    return (int(m.group(1)), m.group(2)) if m else (None, None)


def list_dataset(root):
    """root/<user_id>_<nama>/*.jpg -> {nama_folder: [Path, ...]} (gambar belum dimuat)."""
    out = {}
    root = Path(root)
    if not root.exists():
        return out
    for pdir in sorted(p for p in root.iterdir() if p.is_dir()):
        files = [f for f in sorted(pdir.iterdir()) if f.suffix.lower() in IMG_EXTS]
        if files:
            out[pdir.name] = files
    return out


def load_images(paths):
    """List path -> array uint8 RGB (N, 160, 160, 3). File rusak dilewati dengan peringatan."""
    imgs = []
    for p in paths:
        bgr = read_image(p)
        if bgr is None:
            print("[WARN] gagal baca", p)
            continue
        imgs.append(cv2.resize(cv2.cvtColor(bgr, cv2.COLOR_BGR2RGB), (IMG_SIZE, IMG_SIZE)))
    return np.stack(imgs) if imgs else np.empty((0, IMG_SIZE, IMG_SIZE, 3), np.uint8)
