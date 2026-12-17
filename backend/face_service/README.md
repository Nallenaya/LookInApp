# LookIn – Face Recognition: Full DeepFace (Detection, Alignment & Embedding)

Sistem presensi pengenalan wajah **1:1** berbasis **Full DeepFace** (default: model embedding `Facenet512` 512-D L2-normalized + detektor/aligner `mtcnn` untuk API/batch dan `opencv` untuk webcam live).

Karyawan baru yang didaftarkan lewat API (`/register`, `/register-batch`) atau webcam (`verify_webcam.py register`) langsung dideteksi, di-align, dan diekstrak template embedding DeepFace-nya sehingga **langsung bisa presensi tanpa perlu training ulang**.

## Komponen Utama
```
config.py              pengaturan terpusat DeepFace (model, detektor, DB, threshold)
model.py               DeepFaceEmbedder (Facenet512 / ArcFace / Facenet / SFace / dll)
face_utils.py          deteksi wajah & eye-alignment (DeepFace.extract_faces) + filter kualitas
matching.py            cosine similarity top-k & manajemen template JSON
photo_store.py         simpan foto wajah ke dataset/processed + dataset/raw + catat di MySQL
database.py            koneksi & query MySQL (face_photos, face_models, face_verification_logs)
enroll_from_folder.py  catat dataset/processed ke MySQL & bangun template DeepFace
train.py               sinkronisasi ulang template + kalibrasi threshold + catat face_models
evaluate.py            evaluasi Leave-One-Out, ROC-AUC, EER, FRR/FAR & simpan threshold
model_report.py        laporan akurasi lengkap + grafik perbandingan
verify_webcam.py       demo webcam register & presensi 1:1 real-time
api.py                 layanan REST API FastAPI (kompatibel dengan kontrak Laravel/Flutter)
```

## Langkah Menjalankan
```bash
pip install -r requirements.txt
# Jika webcam cv2.imshow error setelah instalasi deepface (tertimpa versi headless):
# pip uninstall -y opencv-contrib-python-headless && pip install --force-reinstall --no-deps opencv-contrib-python
python database.py                      # buat tabel MySQL
python prepare_dataset.py               # (opsional) deteksi + align foto baru di dataset/raw
python enroll_from_folder.py            # catat dataset/processed ke DB & bangun template DeepFace
python evaluate.py --save-threshold     # evaluasi LOO & kalibrasi threshold DeepFace
python model_report.py                  # laporan akurasi lengkap + grafik
```

Webcam & API:
```bash
python verify_webcam.py register --user-id 5 --name Andi
python verify_webcam.py verify --user-id 1
python manage_users.py list
uvicorn api:app --host 0.0.0.0 --port 8000
```

## Ganti Model atau Detektor DeepFace (Opsional)
Atur environment variable sebelum menjalankan API/skrip:
- `DEEPFACE_MODEL`: `Facenet512` (default), `ArcFace`, `Facenet`, `SFace`, `GhostFaceNet`, `VGG-Face`
- `DEEPFACE_DETECTOR`: `mtcnn` (default), `retinaface`, `opencv`, `ssd`, `yunet`, `mediapipe`
- `WEBCAM_DETECTOR`: `opencv` (default cepat), `mtcnn`, `retinaface`, `yunet`
- `REGISTER_CONSISTENCY_THRESHOLD`: ambang kemiripan antar-pose dalam satu registrasi (default `0.60` untuk `Facenet512`; menolak registrasi jika foto pose berisi orang berbeda -> `reason: WAJAH_TIDAK_KONSISTEN`)
- `MIN_REGISTER_POSES`: minimal pose yang harus dikirim pada `/register-batch` (default `1`; seluruh pose yang dikirim wajib valid/terdeteksi wajah atau ditolak -> `reason: POSE_TIDAK_LENGKAP`)
