# LookInApp

Sistem presensi dan pengajuan karyawan berbasis **Laravel 12** (backend API & web admin) dan **Flutter** (aplikasi mobile HRD & karyawan), disertai dukungan integrasi layanan pengenalan wajah.

## Struktur Direktori

```text
LookInApp/
├── backend/                  # Laravel 12 REST API & panel admin web
│   ├── app/
│   │   ├── Contracts/        # Kontrak layanan (FaceRecognitionProvider)
│   │   ├── Http/             # Controllers (Api & AdminWeb) dan Middleware
│   │   └── Models/           # Eloquent models (User, Presensi, EmployeeRequest, FaceRecognitionLog)
│   ├── database/             # Migrations dan Seeders
│   ├── docs/                 # Dokumentasi integrasi pengenalan wajah
│   ├── face_service/         # Ruang kerja layanan AI/pengenalan wajah
│   ├── routes/               # Definisi rute API & web
│   └── tests/                # Feature & Unit tests PHPUnit
├── frontend/                 # Aplikasi Flutter (Android, iOS, Web)
│   ├── assets/images/        # Aset logo & ikon
│   ├── lib/
│   │   ├── main.dart         # Entry point, LookInApp, dan AuthWrapper
│   │   ├── providers/        # State management (AuthProvider)
│   │   ├── services/         # HTTP client & endpoint API (ApiService)
│   │   ├── theme/            # Warna, shadow, dan tema aplikasi (AppTheme)
│   │   ├── widgets/          # Komponen UI bersama & modul kamera presensi
│   │   │   └── camera/       # Implementasi kamera (native & web)
│   │   └── screens/
│   │       ├── auth/         # LoginScreen & RoleAccessScreen
│   │       ├── shared/       # Layar bersama HRD & Karyawan (profil, ubah sandi, syarat, privasi)
│   │       ├── hrd/          # Dashboard & fitur khusus HRD
│   │       └── karyawan/     # Dashboard & fitur khusus Karyawan
│   └── test/                 # Flutter unit & widget tests
└── lookinapp.sql             # Dump SQL database MySQL siap impor
```

## Menjalankan Proyek

### 1. Database
Impor `lookinapp.sql` ke database MySQL `lookinapp`, atau jalankan migrasi dari `backend/`.

### 2. Backend (Laravel)
```powershell
cd backend
php artisan serve
```
Jalankan test backend:
```powershell
cd backend
php artisan test
```

### 3. Frontend (Flutter)
```powershell
cd frontend
flutter pub get
flutter run
```
Jalankan static analysis dan test frontend:
```powershell
cd frontend
flutter analyze
flutter test
```
