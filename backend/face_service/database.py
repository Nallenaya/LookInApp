"""Koneksi ke MySQL (yang sama dengan yang dibuka di SQLyog).
Jalankan `python database.py` untuk membuat database + tabel dari sql/schema.sql."""
import json

import mysql.connector

from config import BASE_DIR, DB_CONFIG


def get_conn(with_db=True):
    cfg = {**DB_CONFIG, "connection_timeout": 5}
    if not with_db:
        cfg.pop("database", None)
    return mysql.connector.connect(**cfg)


def _run(sql, params=None, fetch=False):
    conn = get_conn()
    try:
        cur = conn.cursor()
        cur.execute(sql, params or ())
        if fetch:
            return cur.fetchall()
        conn.commit()
        return cur.rowcount
    finally:
        conn.close()


def init_tables():
    db_name = DB_CONFIG["database"]
    conn = get_conn(with_db=False)
    try:
        cur = conn.cursor()
        cur.execute(f"CREATE DATABASE IF NOT EXISTS `{db_name}` CHARACTER SET utf8mb4")
        conn.commit()
    finally:
        conn.close()

    sql = (BASE_DIR / "sql" / "schema.sql").read_text(encoding="utf-8")
    sql = "\n".join(l for l in sql.splitlines() if not l.strip().startswith("--"))
    conn = get_conn()
    try:
        cur = conn.cursor()
        for stmt in [s.strip() for s in sql.split(";") if s.strip()]:
            cur.execute(stmt)
        # migrasi: tabel log versi lama belum punya kolom predicted_user_id
        cur.execute(
            "SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=%s "
            "AND TABLE_NAME='face_verification_logs' AND COLUMN_NAME='predicted_user_id'", (db_name,))
        if cur.fetchone()[0] == 0:
            cur.execute("ALTER TABLE face_verification_logs "
                        "ADD COLUMN predicted_user_id BIGINT UNSIGNED NULL AFTER user_id")
            print("[OK] Kolom predicted_user_id ditambahkan ke face_verification_logs.")
        conn.commit()
    finally:
        conn.close()
    print(f"[OK] Database '{db_name}' & tabel face_photos, face_models, face_verification_logs siap.")


# ---------------- foto wajah terdaftar ----------------
def add_photo(user_id, person_name, pose, image_path, quality=0.0, source="dataset"):
    """INSERT IGNORE: aman dipanggil berulang untuk file yang sama. Return 1 jika baru dicatat."""
    return _run("INSERT IGNORE INTO face_photos (user_id, person_name, pose, image_path, "
                "quality_score, source) VALUES (%s,%s,%s,%s,%s,%s)",
                (int(user_id), person_name, pose, str(image_path), float(quality), source))


def delete_photos(user_id, source=None):
    """Hapus catatan foto milik user (opsional hanya yang source tertentu).
    Return daftar image_path yang dihapus (file-nya dihapus oleh photo_store)."""
    if source:
        rows = _run("SELECT image_path FROM face_photos WHERE user_id=%s AND source=%s",
                    (int(user_id), source), fetch=True)
        _run("DELETE FROM face_photos WHERE user_id=%s AND source=%s", (int(user_id), source))
    else:
        rows = _run("SELECT image_path FROM face_photos WHERE user_id=%s", (int(user_id),), fetch=True)
        _run("DELETE FROM face_photos WHERE user_id=%s", (int(user_id),))
    return [r[0] for r in rows]


def count_photos(user_id):
    return _run("SELECT COUNT(*) FROM face_photos WHERE user_id=%s", (int(user_id),), fetch=True)[0][0]


def get_person_name(user_id, model_version=None):
    """Nama pemilik akun dari face_photos, atau None. (model_version diabaikan, hanya
    dipertahankan agar pemanggilan lama tidak error)"""
    rows = _run("SELECT MAX(person_name) FROM face_photos WHERE user_id=%s", (int(user_id),), fetch=True)
    return rows[0][0] if rows and rows[0][0] else None


def list_users():
    """[(user_id, nama, jumlah_foto), ...]"""
    return _run("SELECT user_id, MAX(person_name), COUNT(*) FROM face_photos "
                "GROUP BY user_id ORDER BY user_id", fetch=True)


# ---------------- model & log ----------------
def register_model(version, arch, label_map, val_acc, test_acc, threshold=None):
    return _run("INSERT INTO face_models (model_version, arch, num_classes, label_map, val_acc, "
                "test_acc, threshold) VALUES (%s,%s,%s,%s,%s,%s,%s)",
                (version, arch, len(label_map["user_ids"]), json.dumps(label_map),
                 None if val_acc is None else float(val_acc),
                 None if test_acc is None else float(test_acc),
                 None if threshold is None else float(threshold)))


def log_verification(user_id, score, threshold, matched, reason, source="api", predicted_user_id=None):
    return _run("INSERT INTO face_verification_logs (user_id, predicted_user_id, score, threshold, "
                "matched, reason, source) VALUES (%s,%s,%s,%s,%s,%s,%s)",
                (int(user_id), None if predicted_user_id is None else int(predicted_user_id),
                 None if score is None else float(score),
                 None if threshold is None else float(threshold), int(bool(matched)), reason, source))


if __name__ == "__main__":
    init_tables()
