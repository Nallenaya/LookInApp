"""Model Face Recognition Full DeepFace.
Menggunakan DeepFace.build_model + DeepFace.represent dengan normalisasi L2."""
import hashlib
import os
from pathlib import Path

import cv2
import numpy as np
from deepface import DeepFace

from config import DEEPFACE_ALIGN, DEEPFACE_MODEL, DEEPFACE_NORMALIZATION, MODEL_DIR


class DeepFaceEmbedder:
    """Wrapper penuh untuk model pengenalan wajah DeepFace (Facenet512, ArcFace, dll)."""

    def __init__(
        self,
        model_name: str = DEEPFACE_MODEL,
        normalization: str = DEEPFACE_NORMALIZATION,
        align: bool = DEEPFACE_ALIGN,
    ):
        self.model_name = model_name
        self.normalization = normalization
        self.align = align
        self.client = DeepFace.build_model(model_name=self.model_name, task="facial_recognition")
        self.input_shape = getattr(self.client, "input_shape", (160, 160))
        self.output_shape = getattr(self.client, "output_shape", None)

    @staticmethod
    def _to_bgr(face_rgb):
        arr = np.asarray(face_rgb)
        if arr.dtype != np.uint8:
            arr = np.clip(arr, 0, 255).astype(np.uint8)
        return cv2.cvtColor(arr, cv2.COLOR_RGB2BGR)

    def embed_bgr(self, face_bgr) -> np.ndarray:
        """face_bgr: wajah BGR (H, W, 3) hasil deteksi/align -> vektor unit L2 float32."""
        res = DeepFace.represent(
            img_path=face_bgr,
            model_name=self.model_name,
            detector_backend="skip",
            align=False,
            normalization=self.normalization,
            l2_normalize=True,
            enforce_detection=False,
        )
        emb = np.asarray(res[0]["embedding"], dtype="float32")
        norm = float(np.linalg.norm(emb))
        return emb / max(norm, 1e-8)

    def embed_rgb(self, face_rgb) -> np.ndarray:
        """face_rgb: wajah RGB (H, W, 3) -> vektor unit L2 float32."""
        return self.embed_bgr(self._to_bgr(face_rgb))

    def embed_batch_rgb(self, faces_rgb) -> np.ndarray:
        """Ekstrak embedding batch wajah RGB secara efisien."""
        if len(faces_rgb) == 0:
            dim = self.output_shape if isinstance(self.output_shape, int) else 512
            return np.empty((0, dim), dtype="float32")
        bgr_list = [self._to_bgr(img) for img in faces_rgb]
        res_batch = DeepFace.represent(
            img_path=bgr_list,
            model_name=self.model_name,
            detector_backend="skip",
            align=False,
            normalization=self.normalization,
            l2_normalize=True,
            enforce_detection=False,
        )
        embs = []
        for item in res_batch:
            obj = item[0] if isinstance(item, list) else item
            vec = np.asarray(obj["embedding"], dtype="float32")
            norm = float(np.linalg.norm(vec))
            embs.append(vec / max(norm, 1e-8))
        return np.stack(embs)

    def represent_image(self, img_or_path, detector_backend: str = "mtcnn"):
        """Deteksi + alignment + embedding langsung lewat pipeline DeepFace.represent."""
        res = DeepFace.represent(
            img_path=img_or_path,
            model_name=self.model_name,
            detector_backend=detector_backend,
            align=self.align,
            normalization=self.normalization,
            l2_normalize=True,
            enforce_detection=True,
        )
        if not res:
            return None
        best = max(res, key=lambda r: r["facial_area"]["w"] * r["facial_area"]["h"])
        vec = np.asarray(best["embedding"], dtype="float32")
        norm = float(np.linalg.norm(vec))
        return vec / max(norm, 1e-8)


def load_active_embedder(model_name: str = DEEPFACE_MODEL) -> DeepFaceEmbedder:
    """Muat embedder DeepFace aktif sesuai config.DEEPFACE_MODEL."""
    return DeepFaceEmbedder(model_name=model_name)


def compute_embedding(embedder: DeepFaceEmbedder, face_rgb) -> np.ndarray:
    """Hitung embedding L2-normalized dari gambar wajah RGB."""
    return embedder.embed_rgb(face_rgb)


def compute_embeddings_batch(embedder: DeepFaceEmbedder, faces_rgb) -> np.ndarray:
    """Hitung embedding L2-normalized untuk batch gambar wajah RGB."""
    return embedder.embed_batch_rgb(faces_rgb)


def deepface_weights_dir() -> Path:
    home = Path(os.getenv("DEEPFACE_HOME", str(MODEL_DIR)))
    return home / ".deepface" / "weights"


def find_weights_file(model_name: str = DEEPFACE_MODEL):
    wdir = deepface_weights_dir()
    if not wdir.exists():
        return None
    slug = model_name.lower().replace("-", "").replace("_", "")
    for f in sorted(wdir.iterdir()):
        if f.is_file() and slug in f.name.lower().replace("-", "").replace("_", ""):
            return f
    return None


def model_fingerprint(model_name: str = DEEPFACE_MODEL) -> str:
    name = str(model_name)
    wf = find_weights_file(name)
    if wf is not None and wf.exists():
        h = hashlib.sha1()
        with open(wf, "rb") as f:
            for chunk in iter(lambda: f.read(1 << 20), b""):
                h.update(chunk)
        return f"deepface-{name.lower()}-{h.hexdigest()[:10]}"
    digest = hashlib.sha1(name.encode("utf-8")).hexdigest()[:10]
    return f"deepface-{name.lower()}-{digest}"
