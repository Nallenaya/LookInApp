-- Jalankan di SQLyog pada database `lookin` (atau jalankan `python database.py`).
-- Tabel ini TIDAK menyentuh tabel milik tim IF (users, presensis, dll).
-- user_id = id akun di tabel users milik Laravel (BIGINT UNSIGNED).
-- Tabel lama `face_templates` tidak dipakai lagi; boleh dibiarkan atau di-DROP.

-- Catatan foto wajah terdaftar (file gambarnya ada di dataset/processed = data training)
CREATE TABLE IF NOT EXISTS face_photos (
  id            BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id       BIGINT UNSIGNED NOT NULL,
  person_name   VARCHAR(100)    NULL,
  pose          VARCHAR(20)     NOT NULL DEFAULT 'front',
  image_path    VARCHAR(191)    NOT NULL,
  quality_score FLOAT           NULL,
  source        VARCHAR(20)     NOT NULL DEFAULT 'dataset',
  created_at    TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_fp_user (user_id),
  UNIQUE KEY uq_fp_path (image_path)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Riwayat model hasil training (siapa saja yang dikenali tiap versi model)
CREATE TABLE IF NOT EXISTS face_models (
  id            BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  model_version VARCHAR(80)  NOT NULL,
  arch          VARCHAR(30)  NOT NULL,
  num_classes   INT          NOT NULL,
  label_map     LONGTEXT     NOT NULL,
  val_acc       FLOAT        NULL,
  test_acc      FLOAT        NULL,
  threshold     FLOAT        NULL,
  created_at    TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Riwayat tiap percobaan scan. predicted_user_id = siapa yang DITEBAK model (untuk melacak salah kenali)
CREATE TABLE IF NOT EXISTS face_verification_logs (
  id                BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id           BIGINT UNSIGNED NOT NULL,
  predicted_user_id BIGINT UNSIGNED NULL,
  score             FLOAT        NULL,
  threshold         FLOAT        NULL,
  matched           TINYINT(1)   NOT NULL DEFAULT 0,
  reason            VARCHAR(40)  NOT NULL DEFAULT 'OK',
  source            VARCHAR(20)  NOT NULL DEFAULT 'api',
  created_at        TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_fvl_user (user_id),
  KEY idx_fvl_time (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
