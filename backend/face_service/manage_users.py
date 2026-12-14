"""Kelola daftar & penghapusan karyawan terdaftar (MySQL + dataset/processed + dataset/raw + template DeepFace).
Contoh:
  python manage_users.py list
  python manage_users.py delete --user-id 5
  python manage_users.py delete --user-id 5 --yes --retrain"""
import argparse
import subprocess
import sys

from config import BASE_DIR, DEEPFACE_MODEL, IMG_EXTS, PROC_DIR, RAW_DIR, TEMPLATES_PATH
from database import list_users
from face_utils import parse_folder
from matching import load_templates
from photo_store import delete_user_photos


def _folder_counts(root):
    out = {}
    if not root.exists():
        return out
    for d in sorted(p for p in root.iterdir() if p.is_dir()):
        uid, name = parse_folder(d.name)
        if uid is not None:
            cnt = sum(1 for f in d.iterdir() if f.is_file() and f.suffix.lower() in IMG_EXTS)
            out[uid] = (name, cnt, d.name)
    return out


def cmd_list():
    raw = _folder_counts(RAW_DIR)
    proc = _folder_counts(PROC_DIR)
    db_map = {}
    try:
        db_map = {u: (n, c) for u, n, c in list_users()}
    except Exception as exc:
        print(f"[WARN] MySQL tidak terhubung ({exc}). Menampilkan isi folder saja.")

    in_model = set(load_templates().keys()) if TEMPLATES_PATH.exists() else set()

    all_ids = sorted(set(raw) | set(proc) | set(db_map) | in_model)
    if not all_ids:
        print("Belum ada karyawan terdaftar.")
        return

    print(f"{'ID':>4}  {'Nama':18s}  {'DB':>4}  {'Proc':>5}  {'Raw':>4}  {'Di Template DeepFace?'}")
    print("-" * 65)
    for uid in all_ids:
        name = (db_map.get(uid, (None,))[0]
                or proc.get(uid, (None,))[0]
                or raw.get(uid, (None,))[0]
                or "-")
        db_n = db_map.get(uid, (None, 0))[1]
        proc_n = proc.get(uid, (None, 0))[1]
        raw_n = raw.get(uid, (None, 0))[1]
        mdl = "YA" if uid in in_model else "BELUM"
        print(f"{uid:>4}  {str(name):18s}  {db_n:>4}  {proc_n:>5}  {raw_n:>4}  {mdl}")


def cmd_delete(user_id, yes=False, keep_raw=False, retrain=False):
    raw = _folder_counts(RAW_DIR).get(user_id)
    proc = _folder_counts(PROC_DIR).get(user_id)
    name = (proc and proc[0]) or (raw and raw[0]) or f"User {user_id}"

    if not yes:
        ans = input(f"Hapus SEMUA data wajah user_id={user_id} ({name}) dari DB & folder dataset? [y/N]: ")
        if ans.strip().lower() not in ("y", "ya", "yes"):
            print("Dibatalkan.")
            return

    removed = delete_user_photos(user_id, source=None, include_raw=not keep_raw)
    print(f"[OK] Dihapus {removed} file foto + catatan DB + template DeepFace untuk user_id={user_id} ({name}).")
    if retrain:
        print(f"[INFO] Menyinkronkan ulang template & threshold DeepFace ({DEEPFACE_MODEL})...")
        rc = subprocess.run([sys.executable, "train.py", "--model-name", DEEPFACE_MODEL], cwd=str(BASE_DIR)).returncode
        if rc != 0:
            raise SystemExit(f"train.py gagal dengan kode {rc}")
    else:
        print("[INFO] Template karyawan sudah langsung dihapus.")


def main():
    ap = argparse.ArgumentParser(description="Kelola daftar dan hapus karyawan LookIn (DeepFace)")
    sub = ap.add_subparsers(dest="cmd", required=True)
    sub.add_parser("list", help="tampilkan semua karyawan di DB, folder dataset, dan template DeepFace")

    d = sub.add_parser("delete", help="hapus karyawan dari DB & folder dataset")
    d.add_argument("--user-id", type=int, required=True)
    d.add_argument("--yes", "-y", action="store_true", help="tanpa konfirmasi")
    d.add_argument("--keep-raw", action="store_true", help="jangan hapus foto di dataset/raw")
    d.add_argument("--retrain", action="store_true", help="bangun ulang template & kalibrasi threshold DeepFace")

    args = ap.parse_args()
    if args.cmd == "list":
        cmd_list()
    else:
        cmd_delete(args.user_id, yes=args.yes, keep_raw=args.keep_raw, retrain=args.retrain)


if __name__ == "__main__":
    main()
