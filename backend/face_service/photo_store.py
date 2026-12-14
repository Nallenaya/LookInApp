"""Menyimpan foto wajah hasil registrasi ke folder dataset/processed/<user_id>_<nama>/
(dan dataset/raw/<user_id>_<nama>/ bila foto asli diberikan) DAN mencatatnya di MySQL.
Folder tersebut = data training model."""
import re
import shutil
import time

import numpy as np

from config import PROC_DIR, RAW_DIR
from database import add_photo, delete_photos, get_person_name
from face_utils import write_image
from matching import remove_templates


def _safe(name):
    return re.sub(r"[^A-Za-z0-9]+", "", name or "") or "user"


def _resolve_folder(base_dir, user_id, person_name=None):
    existing = sorted(base_dir.glob(f"{int(user_id)}_*"))
    if existing:
        return existing[0]
    name_hint = person_name
    if not name_hint:
        try:
            name_hint = get_person_name(user_id)
        except Exception:
            name_hint = None
    folder = base_dir / f"{int(user_id)}_{_safe(name_hint)}"
    folder.mkdir(parents=True, exist_ok=True)
    return folder


def user_folder(user_id, person_name=None):
    return _resolve_folder(PROC_DIR, user_id, person_name)


def save_face(face_rgb, user_id, person_name, pose, quality, source="api", raw_bgr=None):
    """face_rgb: wajah 160x160 RGB hasil extract_face. Return path relatif 'folder/file.jpg'."""
    folder = user_folder(user_id, person_name)
    stamp = int(time.time() * 1000)
    fn = f"{pose}_{source}_{stamp}.jpg"
    write_image(folder / fn, np.ascontiguousarray(face_rgb[:, :, ::-1]))   # RGB -> BGR
    raw_folder = _resolve_folder(RAW_DIR, user_id, folder.name.split("_", 1)[1])
    if raw_bgr is not None:
        write_image(raw_folder / fn, np.ascontiguousarray(raw_bgr))
    rel = f"{folder.name}/{fn}"
    add_photo(user_id, folder.name.split("_", 1)[1], pose, rel, quality, source)
    return rel


def delete_user_photos(user_id, source=None, include_raw=False):
    """Hapus catatan DB + file gambarnya. source=None -> semua foto user itu.
    include_raw=True juga menghapus folder/foto di dataset/raw dan sisa file di dataset/processed.
    Return jumlah file yang terhapus."""
    removed = 0
    try:
        deleted_rels = delete_photos(user_id, source)
    except Exception:
        deleted_rels = []
    for rel in deleted_rels:
        f = PROC_DIR / rel
        if f.exists():
            f.unlink()
            removed += 1
        if f.parent.exists() and not any(f.parent.iterdir()):
            f.parent.rmdir()

    if source is None or include_raw:
        uid_prefix = f"{int(user_id)}_*"
        targets = [PROC_DIR] + ([RAW_DIR] if include_raw else [])
        for base in targets:
            for d in list(base.glob(uid_prefix)):
                if d.is_dir():
                    removed += sum(1 for p in d.rglob("*") if p.is_file())
                    shutil.rmtree(d, ignore_errors=True)
    if source is None:
        remove_templates(user_id)
    return removed
