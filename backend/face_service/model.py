"""Model Face Recognition Full DeepFace.
Mendukung model tunggal DeepFace (Facenet512, SFace, ArcFace, dll) maupun
ensemble dual-model DeepFace ('Facenet512+SFace') dengan normalisasi L2."""
import hashlib
import os
from pathlib import Path

import cv2
import numpy as np
from deepface import DeepFace

from config import DEEPFACE_ALIGN, DEEPFACE_MODEL, DEEPFACE_NORMALIZATION, MODEL_DIR

# Bobot ensemble dual-model DeepFace (Facenet512 70% + SFace 30%)
DUAL_COMPONENTS = (
    ("Facenet512", "Facenet2018", 0.70),
    ("SFace", "base", 0.30),
)


def _norm_for(sub_model: str, default_norm: str) -> str:
    if sub_model == "Facenet512":
        return default_norm if default_norm in ("Facenet2018", "Facenet", "base") else "Facenet2018"
    return "base"


class DeepFaceEmbedder:
    """Wrapper penuh untuk model pengenalan wajah DeepFace (tunggal atau dual ensemble)."""

    def __init__(
        self,
        model_name: str = DEEPFACE_MODEL,
        normalization: str = DEEPFACE_NORMALIZATION,
        align: bool = DEEPFACE_ALIGN,
    ):
        self.model_name = model_name
        self.normalization = normalization
        self.align = align
        self.is_dual = model_name == "Facenet512+SFace"

        if self.is_dual:
            self.components = DUAL_COMPONENTS
            self.clients = [
                DeepFace.build_model(model_name=name, task="facial_recognition")
                for name, _, _ in self.components
            ]
            self.client = self.clients[0]
            self.input_shape = getattr(self.client, "input_shape", (160, 160))
            self.output_shape = 640
        else:
            norm = _norm_for(self.model_name, self.normalization)
            self.components = ((self.model_name, norm, 1.0),)
            self.client = DeepFace.build_model(model_name=self.model_name, task="facial_recognition")
            self.clients = [self.client]
            self.input_shape = getattr(self.client, "input_shape", (160, 160))
            self.output_shape = getattr(self.client, "output_shape", 512)

    @staticmethod
    def _to_bgr(face_rgb):
        arr = np.asarray(face_rgb)
        if arr.dtype != np.uint8:
            arr = np.clip(arr, 0, 255).astype(np.uint8)
        return cv2.cvtColor(arr, cv2.COLOR_RGB2BGR)

    @staticmethod
    def _l2(vec) -> np.ndarray:
        v = np.asarray(vec, dtype="float32")
        return v / max(float(np.linalg.norm(v)), 1e-8)

    def _represent_component(self, bgr_input, sub_model: str, norm: str):
        res = DeepFace.represent(
            img_path=bgr_input,
            model_name=sub_model,
            detector_backend="skip",
            align=False,
            normalization=norm,
            l2_normalize=True,
            enforce_detection=False,
        )
        if isinstance(bgr_input, list):
            return np.stack([
                self._l2((item[0] if isinstance(item, list) else item)["embedding"])
                for item in res
            ])
        return self._l2(res[0]["embedding"])

    def embed_bgr(self, face_bgr) -> np.ndarray:
        """face_bgr: wajah BGR (H, W, 3) hasil deteksi/align -> vektor unit L2 float32."""
        if not self.is_dual:
            name, norm, _ = self.components[0]
            return self._represent_component(face_bgr, name, norm)
        parts = [
            self._represent_component(face_bgr, name, norm) * (weight ** 0.5)
            for name, norm, weight in self.components
        ]
        return self._l2(np.concatenate(parts, axis=0))

    def embed_rgb(self, face_rgb) -> np.ndarray:
        """face_rgb: wajah RGB (H, W, 3) -> vektor unit L2 float32."""
        return self.embed_bgr(self._to_bgr(face_rgb))

    def embed_batch_rgb(self, faces_rgb) -> np.ndarray:
        """Ekstrak embedding batch wajah RGB secara efisien."""
        if len(faces_rgb) == 0:
            dim = self.output_shape if isinstance(self.output_shape, int) else 512
            return np.empty((0, dim), dtype="float32")
        bgr_list = [self._to_bgr(img) for img in faces_rgb]
        if not self.is_dual:
            name, norm, _ = self.components[0]
            return self._represent_component(bgr_list, name, norm)
        mats = [
            self._represent_component(bgr_list, name, norm) * (weight ** 0.5)
            for name, norm, weight in self.components
        ]
        merged = np.concatenate(mats, axis=1)
        norms = np.maximum(np.linalg.norm(merged, axis=1, keepdims=True), 1e-8)
        return (merged / norms).astype("float32")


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


def find_weights_files(model_name: str = DEEPFACE_MODEL) -> list[Path]:
    wdir = deepface_weights_dir()
    if not wdir.exists():
        return []
    sub_names = [n for n, _, _ in DUAL_COMPONENTS] if model_name == "Facenet512+SFace" else [model_name]
    found = []
    for sub in sub_names:
        slug = sub.lower().replace("-", "").replace("_", "")
        for f in sorted(wdir.iterdir()):
            if f.is_file() and f.suffix.lower() in (".h5", ".onnx", ".pb", ".pth", ".dat"):
                if slug in f.name.lower().replace("-", "").replace("_", ""):
                    found.append(f)
                    break
    return found


def find_weights_file(model_name: str = DEEPFACE_MODEL):
    files = find_weights_files(model_name)
    return files[0] if files else None


def model_fingerprint(model_name: str = DEEPFACE_MODEL) -> str:
    name = str(model_name)
    wfs = find_weights_files(name)
    h = hashlib.sha1()
    if wfs:
        for wf in wfs:
            with open(wf, "rb") as f:
                for chunk in iter(lambda: f.read(1 << 20), b""):
                    h.update(chunk)
    else:
        h.update(name.encode("utf-8"))
    slug = "".join(c if c.isalnum() else "_" for c in name.lower()).strip("_")
    return f"deepface-{slug}-{h.hexdigest()[:10]}"
