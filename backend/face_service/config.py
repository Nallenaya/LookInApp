"""Konfigurasi terpusat Full DeepFace. Ubah DB_CONFIG sesuai MySQL/SQLyog kamu."""
import json
import os
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent
RAW_DIR = BASE_DIR / "dataset" / "raw"            # foto asli (hasil kamera)
PROC_DIR = BASE_DIR / "dataset" / "processed"     # wajah hasil deteksi & align (160x160)
MODEL_DIR = BASE_DIR / "saved_model"
REPORT_DIR = BASE_DIR / "reports"
for _d in (RAW_DIR, PROC_DIR, MODEL_DIR, REPORT_DIR):
    _d.mkdir(parents=True, exist_ok=True)

# Simpan bobot DeepFace di dalam saved_model/.deepface/weights agar terpusat di proyek
os.environ.setdefault("DEEPFACE_HOME", str(MODEL_DIR))
if not os.getenv("KERAS_HOME"):
    try:
        _kdir = Path.home() / ".keras"
        _kdir.mkdir(parents=True, exist_ok=True)
        _kjson = _kdir / "keras.json"
        if _kjson.exists():
            _kjson.read_text(encoding="utf-8")
    except OSError:
        os.environ["KERAS_HOME"] = str(MODEL_DIR / ".keras")

IMG_SIZE = 160
IMG_EXTS = {".jpg", ".jpeg", ".png", ".bmp", ".webp"}

# Konfigurasi Full DeepFace (default: ensemble dual-model Facenet512 + SFace + detektor 5-landmark YuNet)
DEEPFACE_MODEL = os.getenv("DEEPFACE_MODEL", "Facenet512+SFace")
DEEPFACE_DETECTOR = os.getenv("DEEPFACE_DETECTOR", "yunet")
WEBCAM_DETECTOR = os.getenv("WEBCAM_DETECTOR", "yunet")
DEEPFACE_NORMALIZATION = os.getenv("DEEPFACE_NORMALIZATION", "Facenet2018")
DEEPFACE_ALIGN = os.getenv("DEEPFACE_ALIGN", "1").lower() not in ("0", "false", "no")

DEEPFACE_MODELS = (
    "Facenet512+SFace",
    "Facenet512",
    "ArcFace",
    "Facenet",
    "SFace",
    "GhostFaceNet",
    "VGG-Face",
    "OpenFace",
    "DeepFace",
    "DeepID",
)
DEEPFACE_DETECTORS = (
    "yunet",
    "mtcnn",
    "retinaface",
    "opencv",
    "ssd",
    "mediapipe",
    "centerface",
)

# Cosine similarity default (untuk Facenet512+SFace dikalibrasi khusus agar overlap antar-identitas minimal)
DEEPFACE_DEFAULT_THRESHOLDS = {
    "Facenet512+SFace": 0.58,
    "Facenet512": 0.68,
    "Facenet": 0.60,
    "ArcFace": 0.32,
    "SFace": 0.45,
    "GhostFaceNet": 0.35,
    "VGG-Face": 0.32,
    "OpenFace": 0.90,
    "DeepFace": 0.77,
    "DeepID": 0.985,
    "Dlib": 0.93,
    "Buffalo_L": 0.45,
}


def _slug(name: str) -> str:
    return "".join(c if c.isalnum() else "_" for c in name.lower()).strip("_")


def templates_path_for(model_name: str = DEEPFACE_MODEL) -> Path:
    return MODEL_DIR / f"templates_deepface_{_slug(model_name)}.json"


def threshold_path_for(model_name: str = DEEPFACE_MODEL) -> Path:
    return MODEL_DIR / f"threshold_deepface_{_slug(model_name)}.json"


def label_map_path_for(model_name: str = DEEPFACE_MODEL) -> Path:
    return MODEL_DIR / f"label_map_deepface_{_slug(model_name)}.json"


def fallback_threshold_for(model_name: str = DEEPFACE_MODEL) -> float:
    return float(DEEPFACE_DEFAULT_THRESHOLDS.get(model_name, 0.60))


def consistency_threshold_for(model_name: str = DEEPFACE_MODEL) -> float:
    env_val = os.getenv("REGISTER_CONSISTENCY_THRESHOLD", "").strip()
    if env_val:
        return float(env_val)
    return round(max(0.55, fallback_threshold_for(model_name) - 0.03), 4)


MIN_REGISTER_POSES = int(os.getenv("MIN_REGISTER_POSES", "1"))
REGISTER_CONSISTENCY_THRESHOLD = consistency_threshold_for(DEEPFACE_MODEL)
CROSS_IDENTITY_MARGIN = float(os.getenv("CROSS_IDENTITY_MARGIN", "0.03"))

MODEL_TAG = os.getenv("FACE_MODEL_TAG", _slug(DEEPFACE_MODEL))
TEMPLATES_PATH = templates_path_for(DEEPFACE_MODEL)
LABEL_MAP_PATH = label_map_path_for(DEEPFACE_MODEL)
THRESHOLD_FILE = threshold_path_for(DEEPFACE_MODEL)
FALLBACK_THRESHOLD = fallback_threshold_for(DEEPFACE_MODEL)

# Koneksi MySQL (sama dengan yang kamu buka di SQLyog). Default XAMPP/Laragon.
DB_CONFIG = {
    "host": os.getenv("DB_HOST", "127.0.0.1"),
    "port": int(os.getenv("DB_PORT", "3306")),
    "user": os.getenv("DB_USER", "root"),
    "password": os.getenv("DB_PASSWORD", ""),
    "database": os.getenv("DB_NAME", "lookinapp"),
}

# Filter kualitas foto (ramah pencahayaan ruangan/webcam laptop)
MIN_FACE_PX = 65
MIN_BLUR = 30.0      # variance of Laplacian; makin kecil = makin buram
MIN_BRIGHT = 35
MAX_BRIGHT = 225

API_KEY = os.getenv("FACE_API_KEY", "")  # kosong = tanpa autentikasi (hanya untuk dev)


def load_threshold(model_name: str = DEEPFACE_MODEL) -> float:
    tf_path = threshold_path_for(model_name)
    if tf_path.exists():
        return float(json.loads(tf_path.read_text(encoding="utf-8"))["threshold"])
    fb = fallback_threshold_for(model_name)
    print(f"[WARN] {tf_path.name} belum ada, memakai threshold default DeepFace "
          f"{fb}. Jalankan `python evaluate.py --save-threshold` untuk kalibrasi!")
    return fb


def load_label_map(path=None):
    p = Path(path) if path else LABEL_MAP_PATH
    return json.loads(p.read_text(encoding="utf-8"))
