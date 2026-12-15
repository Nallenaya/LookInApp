-- LookInApp Database Dump
-- Compatible with MySQL 8.0+ / MariaDB / phpMyAdmin / Laravel
-- Generation Time: 2026-12-14

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;

--
-- Database: `lookinapp`
--

-- --------------------------------------------------------

--
-- Table structure for table `cache`
--

DROP TABLE IF EXISTS `cache`;
CREATE TABLE `cache` (
  `key` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `value` mediumtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `expiration` bigint NOT NULL,
  PRIMARY KEY (`key`),
  KEY `cache_expiration_index` (`expiration`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `cache_locks`
--

DROP TABLE IF EXISTS `cache_locks`;
CREATE TABLE `cache_locks` (
  `key` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `owner` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `expiration` bigint NOT NULL,
  PRIMARY KEY (`key`),
  KEY `cache_locks_expiration_index` (`expiration`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `failed_jobs`
--

DROP TABLE IF EXISTS `failed_jobs`;
CREATE TABLE `failed_jobs` (
  `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT,
  `uuid` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `connection` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `queue` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `payload` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `exception` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `failed_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `failed_jobs_uuid_unique` (`uuid`),
  KEY `failed_jobs_connection_queue_failed_at_index` (`connection`,`queue`,`failed_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `jobs`
--

DROP TABLE IF EXISTS `jobs`;
CREATE TABLE `jobs` (
  `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT,
  `queue` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `payload` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `attempts` smallint UNSIGNED NOT NULL,
  `reserved_at` int UNSIGNED DEFAULT NULL,
  `available_at` int UNSIGNED NOT NULL,
  `created_at` int UNSIGNED NOT NULL,
  PRIMARY KEY (`id`),
  KEY `jobs_queue_index` (`queue`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `job_batches`
--

DROP TABLE IF EXISTS `job_batches`;
CREATE TABLE `job_batches` (
  `id` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `name` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `total_jobs` int NOT NULL,
  `pending_jobs` int NOT NULL,
  `failed_jobs` int NOT NULL,
  `failed_job_ids` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `options` mediumtext COLLATE utf8mb4_unicode_ci,
  `cancelled_at` int DEFAULT NULL,
  `created_at` int NOT NULL,
  `finished_at` int DEFAULT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `migrations`
--

DROP TABLE IF EXISTS `migrations`;
CREATE TABLE `migrations` (
  `id` int UNSIGNED NOT NULL AUTO_INCREMENT,
  `migration` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `batch` int NOT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES
(1, '0001_01_01_000000_create_users_table', 1),
(2, '0001_01_01_000001_create_cache_table', 1),
(3, '0001_01_01_000002_create_jobs_table', 1),
(4, '2026_10_31_094130_create_personal_access_tokens_table', 1),
(5, '2026_10_31_100040_create_presensis_table', 1),
(6, '2026_10_31_120000_create_employee_requests_table', 1),
(7, '2026_10_31_120001_add_is_active_to_users_table', 1),
(8, '2026_10_31_120002_add_unique_attendance_per_day', 1),
(9, '2026_10_31_120003_make_attendance_photos_optional', 1),
(10, '2026_11_01_000000_add_face_enrollment_to_users_table', 1),
(11, '2026_11_01_010000_remove_face_enrollment_from_users_table', 1),
(12, '2026_11_02_220000_add_employee_profile_and_break_columns', 1),
(13, '2026_11_14_110000_add_attachment_to_employee_requests_table', 1),
(14, '2026_11_14_120000_add_face_recognition_and_attachment_meta', 1),
(15, '2026_12_14_000000_create_face_service_tables', 1),
(16, '2026_12_14_120000_add_username_to_users_table', 1),
(17, '2026_12_14_150000_normalize_database_relations', 1),
(18, '2026_12_15_000000_create_attendance_sessions_and_flags', 1);

-- --------------------------------------------------------

--
-- Table structure for table `password_reset_tokens`
--

DROP TABLE IF EXISTS `password_reset_tokens`;
CREATE TABLE `password_reset_tokens` (
  `email` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `token` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`email`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `personal_access_tokens`
--

DROP TABLE IF EXISTS `personal_access_tokens`;
CREATE TABLE `personal_access_tokens` (
  `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT,
  `tokenable_type` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `tokenable_id` bigint UNSIGNED NOT NULL,
  `name` text COLLATE utf8mb4_unicode_ci NOT NULL,
  `token` varchar(64) COLLATE utf8mb4_unicode_ci NOT NULL,
  `abilities` text COLLATE utf8mb4_unicode_ci,
  `last_used_at` timestamp NULL DEFAULT NULL,
  `expires_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `personal_access_tokens_token_unique` (`token`),
  KEY `personal_access_tokens_tokenable_type_tokenable_id_index` (`tokenable_type`,`tokenable_id`),
  KEY `personal_access_tokens_expires_at_index` (`expires_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `sessions`
--

DROP TABLE IF EXISTS `sessions`;
CREATE TABLE `sessions` (
  `id` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `user_id` bigint UNSIGNED DEFAULT NULL,
  `ip_address` varchar(45) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `user_agent` text COLLATE utf8mb4_unicode_ci,
  `payload` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `last_activity` int NOT NULL,
  PRIMARY KEY (`id`),
  KEY `sessions_user_id_index` (`user_id`),
  KEY `sessions_last_activity_index` (`last_activity`),
  CONSTRAINT `sessions_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `users`
--

DROP TABLE IF EXISTS `users`;
CREATE TABLE `users` (
  `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT,
  `name` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `username` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `email` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `email_verified_at` timestamp NULL DEFAULT NULL,
  `password` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `role` enum('admin','hrd','karyawan') COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'karyawan',
  `remember_token` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT '1',
  `employee_id` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `phone` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `division` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `position` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `address` text COLLATE utf8mb4_unicode_ci,
  `gender` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `birth_date` date DEFAULT NULL,
  `joined_date` date DEFAULT NULL,
  `shift_time` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `branch` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `avatar` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `face_depan` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `face_samping_kiri` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `face_samping_kanan` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `face_menunduk` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `face_menengadah` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `face_embedding` longtext COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `face_enrolled_at` timestamp NULL DEFAULT NULL,
  `is_face_registered` tinyint(1) NOT NULL DEFAULT '0',
  PRIMARY KEY (`id`),
  UNIQUE KEY `users_username_unique` (`username`),
  UNIQUE KEY `users_email_unique` (`email`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `users`
-- 3 akun default demo (ID 1-3: admin, hrd, karyawan) + 9 karyawan dataset wajah (ID 4-12)
-- Password akun demo (ID 1-11): password123
-- Login menggunakan username + password
--

INSERT INTO `users` (`id`, `name`, `username`, `email`, `email_verified_at`, `password`, `role`, `remember_token`, `created_at`, `updated_at`, `is_active`, `employee_id`, `phone`, `division`, `position`, `address`, `gender`, `birth_date`, `joined_date`, `shift_time`, `branch`, `avatar`, `face_depan`, `face_samping_kiri`, `face_samping_kanan`, `face_menunduk`, `face_menengadah`, `face_embedding`, `face_enrolled_at`, `is_face_registered`) VALUES
(1, 'Jane Cooper', 'admin', 'admin@lookin.com', NULL, '$2y$12$3vapxeMlHMxS3U0SrVUb1.WcF2ph7wW84z7WJT3ehpK0sk1cpTNSi', 'admin', NULL, '2026-12-14 10:00:00', '2026-12-14 10:00:00', 1, 'ADM-001', '081298765430', 'Manajemen', 'Administrator', 'Jl. Sudirman No. 45, Jakarta Pusat', 'Perempuan', '1995-04-12', '2020-06-25', '08:00:00 - 17:00:00', 'Jakarta', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0),
(2, 'HRD LookIn', 'hrd', 'hrd@lookin.com', NULL, '$2y$12$3vapxeMlHMxS3U0SrVUb1.WcF2ph7wW84z7WJT3ehpK0sk1cpTNSi', 'hrd', NULL, '2026-12-14 10:00:00', '2026-12-14 10:00:00', 1, 'HR-001', '081122334455', 'Human Resources', 'HR Manager', 'Jakarta Selatan', 'Perempuan', '1992-05-14', '2021-01-10', '08:00:00 - 17:00:00', 'Jakarta', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0),
(3, 'Karyawan Demo', 'karyawan', 'karyawan@lookin.com', NULL, '$2y$12$3vapxeMlHMxS3U0SrVUb1.WcF2ph7wW84z7WJT3ehpK0sk1cpTNSi', 'karyawan', NULL, '2026-12-14 10:00:00', '2026-12-14 10:00:00', 1, 'K-000', '081345678900', 'Divisi Operasional', 'Staff Operasional', 'Yogyakarta', 'Laki-Laki', '1999-01-15', '2023-01-10', '08:00:00 - 17:00:00', 'Kantor Yogyakarta', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0),
(4, 'Lintang', 'lintang', 'lintang@lookin.com', NULL, '$2y$12$3vapxeMlHMxS3U0SrVUb1.WcF2ph7wW84z7WJT3ehpK0sk1cpTNSi', 'karyawan', NULL, '2026-12-14 10:00:00', '2026-12-14 10:00:00', 1, 'K-001', '081200000004', 'Divisi IT', 'Software Engineer', 'Yogyakarta', 'Perempuan', '1999-03-10', '2023-02-01', '08:00:00 - 17:00:00', 'Kantor Yogyakarta', NULL, NULL, NULL, NULL, NULL, NULL, NULL, '2026-12-14 10:00:00', 1),
(5, 'Azhara', 'azhara', 'azhara@lookin.com', NULL, '$2y$12$3vapxeMlHMxS3U0SrVUb1.WcF2ph7wW84z7WJT3ehpK0sk1cpTNSi', 'karyawan', NULL, '2026-12-14 10:00:00', '2026-12-14 10:00:00', 1, 'K-002', '081200000005', 'Divisi Desain', 'UI/UX Designer', 'Yogyakarta', 'Perempuan', '2000-04-12', '2023-02-15', '08:00:00 - 17:00:00', 'Kantor Yogyakarta', NULL, NULL, NULL, NULL, NULL, NULL, NULL, '2026-12-14 10:00:00', 1),
(6, 'Ika', 'ika', 'ika@lookin.com', NULL, '$2y$12$3vapxeMlHMxS3U0SrVUb1.WcF2ph7wW84z7WJT3ehpK0sk1cpTNSi', 'karyawan', NULL, '2026-12-14 10:00:00', '2026-12-14 10:00:00', 1, 'K-003', '081200000006', 'Divisi Keuangan', 'Akuntan', 'Sleman', 'Perempuan', '1998-06-20', '2022-08-01', '08:00:00 - 17:00:00', 'Kantor Yogyakarta', NULL, NULL, NULL, NULL, NULL, NULL, NULL, '2026-12-14 10:00:00', 1),
(7, 'Azzah', 'azzah', 'azzah@lookin.com', NULL, '$2y$12$3vapxeMlHMxS3U0SrVUb1.WcF2ph7wW84z7WJT3ehpK0sk1cpTNSi', 'karyawan', NULL, '2026-12-14 10:00:00', '2026-12-14 10:00:00', 1, 'K-004', '081200000007', 'Divisi Marketing', 'Content Creator', 'Bantul', 'Perempuan', '2000-08-05', '2023-03-01', '08:00:00 - 17:00:00', 'Kantor Yogyakarta', NULL, NULL, NULL, NULL, NULL, NULL, NULL, '2026-12-14 10:00:00', 1),
(8, 'Fajar', 'fajar', 'fajar@lookin.com', NULL, '$2y$12$3vapxeMlHMxS3U0SrVUb1.WcF2ph7wW84z7WJT3ehpK0sk1cpTNSi', 'karyawan', NULL, '2026-12-14 10:00:00', '2026-12-14 10:00:00', 1, 'K-005', '081200000008', 'Divisi IT', 'Backend Developer', 'Solo', 'Laki-Laki', '1998-05-18', '2022-05-10', '08:00:00 - 17:00:00', 'Kantor Yogyakarta', NULL, NULL, NULL, NULL, NULL, NULL, NULL, '2026-12-14 10:00:00', 1),
(9, 'Elang', 'elang', 'elang@lookin.com', NULL, '$2y$12$3vapxeMlHMxS3U0SrVUb1.WcF2ph7wW84z7WJT3ehpK0sk1cpTNSi', 'karyawan', NULL, '2026-12-14 10:00:00', '2026-12-14 10:00:00', 1, 'K-006', '081200000009', 'Divisi Operasional', 'Staff Operasional', 'Semarang', 'Laki-Laki', '1999-07-15', '2022-06-15', '08:00:00 - 17:00:00', 'Kantor Yogyakarta', NULL, NULL, NULL, NULL, NULL, NULL, NULL, '2026-12-14 10:00:00', 1),
(10, 'Khanza', 'khanza', 'khanza@lookin.com', NULL, '$2y$12$3vapxeMlHMxS3U0SrVUb1.WcF2ph7wW84z7WJT3ehpK0sk1cpTNSi', 'karyawan', NULL, '2026-12-14 10:00:00', '2026-12-14 10:00:00', 1, 'K-007', '081200000010', 'Divisi Desain', 'Graphic Designer', 'Yogyakarta', 'Perempuan', '2000-02-18', '2023-01-10', '08:00:00 - 17:00:00', 'Kantor Yogyakarta', NULL, NULL, NULL, NULL, NULL, NULL, NULL, '2026-12-14 10:00:00', 1),
(11, 'Faudan', 'faudan', 'faudan@lookin.com', NULL, '$2y$12$3vapxeMlHMxS3U0SrVUb1.WcF2ph7wW84z7WJT3ehpK0sk1cpTNSi', 'karyawan', NULL, '2026-12-14 10:00:00', '2026-12-14 10:00:00', 1, 'K-008', '081200000011', 'Divisi Marketing', 'SEO Specialist', 'Yogyakarta', 'Laki-Laki', '1996-04-12', '2022-01-20', '08:00:00 - 17:00:00', 'Kantor Yogyakarta', NULL, NULL, NULL, NULL, NULL, NULL, NULL, '2026-12-14 10:00:00', 1),
(12, 'Nallenaya Ilham Putra', 'Nallenaya', 'nallepoetra2809@gmail.com', NULL, '$2y$12$bHWqFI0xvrkvrBeJdD.Tq.GwEwc8JGoqEV3Tgs0oY6djq4sytt7y6', 'karyawan', NULL, '2026-12-14 10:00:00', '2026-12-14 19:06:21', 1, 'K-671', '085727040574', 'Divisi IT', 'Karyawan', 'JL Randu Alas RT 04 RW 09', NULL, NULL, '2026-12-14', '08:00:00 - 17:00:00', 'Kantor Yogyakarta', NULL, 'faces/pQoD29IeXRk2RURLhOFWKcfJ6TUinuoz2u9r4GQ7.jpg', 'faces/Z78RQhrwPW8KyqhBQqdWRO7YoU6Uddgy28Jljexr.jpg', 'faces/p1Gdb7ZkwGkAZrM7Cenu6BEqoGxByhJhD1fSk3oA.jpg', 'faces/NYBdnwO6LJnVVmy39JtBYrn0Hw8CMy0NKO7oBUS1.jpg', 'faces/6jVX469DF9Q3ADB0beTboSTBUSpvB9Tastu07LeQ.jpg', NULL, '2026-12-14 19:06:21', 1);

-- --------------------------------------------------------

--
-- Table structure for table `attendance_sessions`
--

DROP TABLE IF EXISTS `attendance_sessions`;
CREATE TABLE `attendance_sessions` (
  `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT,
  `name` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'Sesi Reguler',
  `check_in_start` time NOT NULL DEFAULT '07:00:00',
  `check_in_end` time NOT NULL DEFAULT '08:00:00',
  `check_out_start` time NOT NULL DEFAULT '16:00:00',
  `check_out_end` time NOT NULL DEFAULT '17:00:00',
  `is_active` tinyint(1) NOT NULL DEFAULT '1',
  `updated_by` bigint UNSIGNED DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `attendance_sessions_updated_by_foreign` (`updated_by`),
  CONSTRAINT `attendance_sessions_updated_by_foreign` FOREIGN KEY (`updated_by`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `attendance_sessions` (`id`, `name`, `check_in_start`, `check_in_end`, `check_out_start`, `check_out_end`, `is_active`, `updated_by`, `created_at`, `updated_at`) VALUES
(1, 'Sesi Reguler', '07:00:00', '08:00:00', '16:00:00', '17:00:00', 1, NULL, '2026-12-15 00:00:00', '2026-12-15 00:00:00');

-- --------------------------------------------------------

--
-- Table structure for table `presensis` (histori dibersihkan)
--

DROP TABLE IF EXISTS `presensis`;
CREATE TABLE `presensis` (
  `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id` bigint UNSIGNED NOT NULL,
  `attendance_session_id` bigint UNSIGNED DEFAULT NULL,
  `tanggal` date NOT NULL,
  `jam_masuk` time NOT NULL,
  `foto_masuk` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `similarity_masuk` decimal(5,2) DEFAULT NULL,
  `jam_pulang` time DEFAULT NULL,
  `foto_pulang` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `similarity_pulang` decimal(5,2) DEFAULT NULL,
  `status` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'bekerja',
  `is_late` tinyint(1) NOT NULL DEFAULT '0',
  `late_minutes` int UNSIGNED NOT NULL DEFAULT '0',
  `is_overtime` tinyint(1) NOT NULL DEFAULT '0',
  `overtime_minutes` int UNSIGNED NOT NULL DEFAULT '0',
  `check_in_status` varchar(30) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `check_out_status` varchar(30) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `jam_mulai_istirahat` time DEFAULT NULL,
  `jam_selesai_istirahat` time DEFAULT NULL,
  `total_istirahat_detik` int UNSIGNED NOT NULL DEFAULT '0',
  `device_info` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `presensis_user_id_tanggal_unique` (`user_id`,`tanggal`),
  KEY `presensis_attendance_session_id_foreign` (`attendance_session_id`),
  CONSTRAINT `presensis_attendance_session_id_foreign` FOREIGN KEY (`attendance_session_id`) REFERENCES `attendance_sessions` (`id`) ON DELETE SET NULL,
  CONSTRAINT `presensis_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `face_recognition_logs` (histori dibersihkan)
--

DROP TABLE IF EXISTS `face_recognition_logs`;
CREATE TABLE `face_recognition_logs` (
  `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id` bigint UNSIGNED NOT NULL,
  `presensi_id` bigint UNSIGNED DEFAULT NULL,
  `action_type` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'attendance',
  `image_path` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `similarity_score` decimal(5,2) DEFAULT NULL,
  `is_matched` tinyint(1) NOT NULL DEFAULT '1',
  `confidence` decimal(5,4) DEFAULT NULL,
  `face_landmarks` json DEFAULT NULL,
  `device_info` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `ip_address` varchar(45) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `face_recognition_logs_user_id_created_at_index` (`user_id`,`created_at`),
  KEY `face_recognition_logs_action_type_created_at_index` (`action_type`,`created_at`),
  KEY `face_recognition_logs_presensi_id_foreign` (`presensi_id`),
  CONSTRAINT `face_recognition_logs_presensi_id_foreign` FOREIGN KEY (`presensi_id`) REFERENCES `presensis` (`id`) ON DELETE SET NULL,
  CONSTRAINT `face_recognition_logs_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `employee_requests` (histori dibersihkan)
--

DROP TABLE IF EXISTS `employee_requests`;
CREATE TABLE `employee_requests` (
  `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id` bigint UNSIGNED NOT NULL,
  `type` enum('cuti','izin','sakit','lembur') COLLATE utf8mb4_unicode_ci NOT NULL,
  `start_date` date NOT NULL,
  `end_date` date DEFAULT NULL,
  `start_time` time DEFAULT NULL,
  `end_time` time DEFAULT NULL,
  `reason` text COLLATE utf8mb4_unicode_ci NOT NULL,
  `attachment` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `attachment_original_name` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `attachment_size` bigint UNSIGNED DEFAULT NULL,
  `status` enum('pending','approved','rejected') COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'pending',
  `reviewed_by` bigint UNSIGNED DEFAULT NULL,
  `reviewed_at` timestamp NULL DEFAULT NULL,
  `reviewer_note` text COLLATE utf8mb4_unicode_ci,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `employee_requests_reviewed_by_foreign` (`reviewed_by`),
  KEY `employee_requests_status_created_at_index` (`status`,`created_at`),
  KEY `employee_requests_user_id_start_date_index` (`user_id`,`start_date`),
  CONSTRAINT `employee_requests_reviewed_by_foreign` FOREIGN KEY (`reviewed_by`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  CONSTRAINT `employee_requests_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `face_photos` (face_service - disinkronkan dengan dataset/processed)
--

DROP TABLE IF EXISTS `face_photos`;
CREATE TABLE `face_photos` (
  `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id` bigint UNSIGNED NOT NULL,
  `person_name` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `pose` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'front',
  `image_path` varchar(191) COLLATE utf8mb4_unicode_ci NOT NULL,
  `quality_score` float DEFAULT NULL,
  `source` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'dataset',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_fp_user` (`user_id`),
  UNIQUE KEY `uq_fp_path` (`image_path`),
  CONSTRAINT `face_photos_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `face_photos` (`id`, `user_id`, `person_name`, `pose`, `image_path`, `quality_score`, `source`) VALUES
(1, 4, 'Lintang', 'down', '4_Lintang/down_webcam_1796813752296.jpg', 0, 'dataset'),
(2, 4, 'Lintang', 'down', '4_Lintang/down_webcam_1796818770075.jpg', 0, 'dataset'),
(3, 4, 'Lintang', 'down', '4_Lintang/down_webcam_1796818809554.jpg', 0, 'dataset'),
(4, 4, 'Lintang', 'front', '4_Lintang/front_webcam_1796813736989.jpg', 0, 'dataset'),
(5, 4, 'Lintang', 'front', '4_Lintang/front_webcam_1796813761370.jpg', 0, 'dataset'),
(6, 4, 'Lintang', 'front', '4_Lintang/front_webcam_1796818758844.jpg', 0, 'dataset'),
(7, 4, 'Lintang', 'front', '4_Lintang/front_webcam_1796818788619.jpg', 0, 'dataset'),
(8, 4, 'Lintang', 'left', '4_Lintang/left_webcam_1796813745904.jpg', 0, 'dataset'),
(9, 4, 'Lintang', 'left', '4_Lintang/left_webcam_1796818762265.jpg', 0, 'dataset'),
(10, 4, 'Lintang', 'left', '4_Lintang/left_webcam_1796818791114.jpg', 0, 'dataset'),
(11, 4, 'Lintang', 'other', '4_Lintang/other_webcam_1796813757886.jpg', 0, 'dataset'),
(12, 4, 'Lintang', 'other', '4_Lintang/other_webcam_1796818777057.jpg', 0, 'dataset'),
(13, 4, 'Lintang', 'other', '4_Lintang/other_webcam_1796818819621.jpg', 0, 'dataset'),
(14, 4, 'Lintang', 'right', '4_Lintang/right_webcam_1796813748891.jpg', 0, 'dataset'),
(15, 4, 'Lintang', 'right', '4_Lintang/right_webcam_1796818765849.jpg', 0, 'dataset'),
(16, 4, 'Lintang', 'right', '4_Lintang/right_webcam_1796818806710.jpg', 0, 'dataset'),
(17, 4, 'Lintang', 'up', '4_Lintang/up_webcam_1796813755345.jpg', 0, 'dataset'),
(18, 4, 'Lintang', 'up', '4_Lintang/up_webcam_1796818774425.jpg', 0, 'dataset'),
(19, 4, 'Lintang', 'up', '4_Lintang/up_webcam_1796818812496.jpg', 0, 'dataset'),
(20, 5, 'Azhara', 'down', '5_Azhara/down_webcam_1796814740808.jpg', 0, 'dataset'),
(21, 5, 'Azhara', 'front', '5_Azhara/front_webcam_1796814687440.jpg', 0, 'dataset'),
(22, 5, 'Azhara', 'left', '5_Azhara/left_webcam_1796814717974.jpg', 0, 'dataset'),
(23, 5, 'Azhara', 'other', '5_Azhara/other_webcam_1796814762198.jpg', 0, 'dataset'),
(24, 5, 'Azhara', 'right', '5_Azhara/right_webcam_1796814727502.jpg', 0, 'dataset'),
(25, 5, 'Azhara', 'up', '5_Azhara/up_webcam_1796814744953.jpg', 0, 'dataset'),
(32, 6, 'Ika', 'down', '6_Ika/down_webcam_1796814863453.jpg', 0, 'dataset'),
(33, 6, 'Ika', 'down', '6_Ika/down_webcam_1796814885822.jpg', 0, 'dataset'),
(34, 6, 'Ika', 'front', '6_Ika/front_webcam_1796814842408.jpg', 0, 'dataset'),
(35, 6, 'Ika', 'front', '6_Ika/front_webcam_1796814875907.jpg', 0, 'dataset'),
(36, 6, 'Ika', 'front', '6_Ika/front_webcam_1796814895088.jpg', 0, 'dataset'),
(37, 6, 'Ika', 'left', '6_Ika/left_webcam_1796814849802.jpg', 0, 'dataset'),
(38, 6, 'Ika', 'left', '6_Ika/left_webcam_1796814878878.jpg', 0, 'dataset'),
(39, 6, 'Ika', 'other', '6_Ika/other_webcam_1796814873524.jpg', 0, 'dataset'),
(40, 6, 'Ika', 'other', '6_Ika/other_webcam_1796814893143.jpg', 0, 'dataset'),
(41, 6, 'Ika', 'right', '6_Ika/right_webcam_1796814852682.jpg', 0, 'dataset'),
(42, 6, 'Ika', 'right', '6_Ika/right_webcam_1796814880849.jpg', 0, 'dataset'),
(43, 6, 'Ika', 'up', '6_Ika/up_webcam_1796814870318.jpg', 0, 'dataset'),
(44, 6, 'Ika', 'up', '6_Ika/up_webcam_1796814889680.jpg', 0, 'dataset'),
(45, 7, 'Azzah', 'down', '7_Azzah/down_webcam_1796816696921.jpg', 0, 'dataset'),
(46, 7, 'Azzah', 'front', '7_Azzah/front_webcam_1796816675785.jpg', 0, 'dataset'),
(47, 7, 'Azzah', 'left', '7_Azzah/left_webcam_1796816684427.jpg', 0, 'dataset'),
(48, 7, 'Azzah', 'other', '7_Azzah/other_webcam_1796816724060.jpg', 0, 'dataset'),
(49, 7, 'Azzah', 'right', '7_Azzah/right_webcam_1796816689413.jpg', 0, 'dataset'),
(50, 7, 'Azzah', 'up', '7_Azzah/up_webcam_1796816705999.jpg', 0, 'dataset'),
(51, 8, 'Fajar', 'down', '8_Fajar/down_webcam_1796813947529.jpg', 0, 'dataset'),
(52, 8, 'Fajar', 'front', '8_Fajar/front_webcam_1796813914067.jpg', 0, 'dataset'),
(53, 8, 'Fajar', 'left', '8_Fajar/left_webcam_1796813923901.jpg', 0, 'dataset'),
(54, 8, 'Fajar', 'other', '8_Fajar/other_webcam_1796813953901.jpg', 0, 'dataset'),
(55, 8, 'Fajar', 'right', '8_Fajar/right_webcam_1796813935269.jpg', 0, 'dataset'),
(56, 8, 'Fajar', 'up', '8_Fajar/up_webcam_1796813951944.jpg', 0, 'dataset'),
(57, 9, 'Elang', 'other', '9_Elang/Screenshot 2026-12-09 185504.jpg', 0, 'dataset'),
(58, 9, 'Elang', 'other', '9_Elang/Screenshot 2026-12-09 185510.jpg', 0, 'dataset'),
(59, 9, 'Elang', 'other', '9_Elang/Screenshot 2026-12-09 185516.jpg', 0, 'dataset'),
(60, 9, 'Elang', 'other', '9_Elang/Screenshot 2026-12-09 185522.jpg', 0, 'dataset'),
(61, 9, 'Elang', 'other', '9_Elang/Screenshot 2026-12-09 185528.jpg', 0, 'dataset'),
(62, 9, 'Elang', 'other', '9_Elang/Screenshot 2026-12-09 185533.jpg', 0, 'dataset'),
(63, 10, 'Khanza', 'other', '10_Khanza/Screenshot 2026-12-09 185620.jpg', 0, 'dataset'),
(64, 10, 'Khanza', 'other', '10_Khanza/Screenshot 2026-12-09 185629.jpg', 0, 'dataset'),
(65, 10, 'Khanza', 'other', '10_Khanza/Screenshot 2026-12-09 185646.jpg', 0, 'dataset'),
(66, 10, 'Khanza', 'other', '10_Khanza/Screenshot 2026-12-09 185652.jpg', 0, 'dataset'),
(67, 10, 'Khanza', 'other', '10_Khanza/Screenshot 2026-12-09 185658.jpg', 0, 'dataset'),
(68, 11, 'Faudan', 'other', '11_Faudan/Screenshot 2026-12-09 185751.jpg', 0, 'dataset'),
(69, 11, 'Faudan', 'other', '11_Faudan/Screenshot 2026-12-09 185756.jpg', 0, 'dataset'),
(70, 11, 'Faudan', 'other', '11_Faudan/Screenshot 2026-12-09 185807.jpg', 0, 'dataset'),
(71, 11, 'Faudan', 'other', '11_Faudan/Screenshot 2026-12-09 185812.jpg', 0, 'dataset'),
(72, 12, 'NallenayaIlhamPutra', 'front', '12_NallenayaIlhamPutra/front_api_1797249978308.jpg', 154.625, 'api'),
(73, 12, 'NallenayaIlhamPutra', 'left', '12_NallenayaIlhamPutra/left_api_1797249978348.jpg', 268.432, 'api'),
(74, 12, 'NallenayaIlhamPutra', 'right', '12_NallenayaIlhamPutra/right_api_1797249978379.jpg', 116.397, 'api'),
(75, 12, 'NallenayaIlhamPutra', 'down', '12_NallenayaIlhamPutra/down_api_1797249978407.jpg', 211.212, 'api'),
(76, 12, 'NallenayaIlhamPutra', 'up', '12_NallenayaIlhamPutra/up_api_1797249978433.jpg', 88.037, 'api');

-- --------------------------------------------------------

--
-- Table structure for table `face_models`
--

DROP TABLE IF EXISTS `face_models`;
CREATE TABLE `face_models` (
  `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT,
  `model_version` varchar(80) COLLATE utf8mb4_unicode_ci NOT NULL,
  `arch` varchar(30) COLLATE utf8mb4_unicode_ci NOT NULL,
  `num_classes` int NOT NULL,
  `label_map` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `val_acc` float DEFAULT NULL,
  `test_acc` float DEFAULT NULL,
  `threshold` float DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `face_models` (`id`, `model_version`, `arch`, `num_classes`, `label_map`, `val_acc`, `test_acc`, `threshold`, `created_at`) VALUES
(1, 'deepface-facenet512-6d17f13847', 'Facenet512', 9, '{"4":"Lintang","5":"Azhara","6":"Ika","7":"Azzah","8":"Fajar","9":"Elang","10":"Khanza","11":"Faudan","12":"NallenayaIlhamPutra"}', 0.9506, 0.9506, 0.65, '2026-12-14 10:00:00');

-- --------------------------------------------------------

--
-- Table structure for table `face_model_user` (Relasi N-to-N: face_models <-> users)
--

DROP TABLE IF EXISTS `face_model_user`;
CREATE TABLE `face_model_user` (
  `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT,
  `face_model_id` bigint UNSIGNED NOT NULL,
  `user_id` bigint UNSIGNED NOT NULL,
  `label_index` int DEFAULT NULL,
  `photo_count` int UNSIGNED NOT NULL DEFAULT '0',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_face_model_user` (`face_model_id`,`user_id`),
  KEY `idx_fmu_user` (`user_id`),
  CONSTRAINT `face_model_user_face_model_id_foreign` FOREIGN KEY (`face_model_id`) REFERENCES `face_models` (`id`) ON DELETE CASCADE,
  CONSTRAINT `face_model_user_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `face_model_user` (`id`, `face_model_id`, `user_id`, `label_index`, `photo_count`, `created_at`, `updated_at`) VALUES
(1, 1, 4, 0, 19, '2026-12-14 10:00:00', '2026-12-14 10:00:00'),
(2, 1, 5, 1, 6, '2026-12-14 10:00:00', '2026-12-14 10:00:00'),
(3, 1, 6, 2, 13, '2026-12-14 10:00:00', '2026-12-14 10:00:00'),
(4, 1, 7, 3, 6, '2026-12-14 10:00:00', '2026-12-14 10:00:00'),
(5, 1, 8, 4, 6, '2026-12-14 10:00:00', '2026-12-14 10:00:00'),
(6, 1, 9, 5, 6, '2026-12-14 10:00:00', '2026-12-14 10:00:00'),
(7, 1, 10, 6, 5, '2026-12-14 10:00:00', '2026-12-14 10:00:00'),
(8, 1, 11, 7, 4, '2026-12-14 10:00:00', '2026-12-14 10:00:00'),
(9, 1, 12, 8, 5, '2026-12-14 10:00:00', '2026-12-14 10:00:00');

-- --------------------------------------------------------

--
-- Table structure for table `face_model_photo` (Relasi N-to-N: face_models <-> face_photos)
--

DROP TABLE IF EXISTS `face_model_photo`;
CREATE TABLE `face_model_photo` (
  `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT,
  `face_model_id` bigint UNSIGNED NOT NULL,
  `face_photo_id` bigint UNSIGNED NOT NULL,
  `split` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'gallery',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_face_model_photo` (`face_model_id`,`face_photo_id`),
  KEY `idx_fmp_photo` (`face_photo_id`),
  CONSTRAINT `face_model_photo_face_model_id_foreign` FOREIGN KEY (`face_model_id`) REFERENCES `face_models` (`id`) ON DELETE CASCADE,
  CONSTRAINT `face_model_photo_face_photo_id_foreign` FOREIGN KEY (`face_photo_id`) REFERENCES `face_photos` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `face_model_photo` (`face_model_id`, `face_photo_id`, `split`, `created_at`, `updated_at`)
SELECT 1, `id`, 'gallery', '2026-12-14 10:00:00', '2026-12-14 10:00:00' FROM `face_photos` ORDER BY `id`;

-- --------------------------------------------------------

--
-- Table structure for table `face_verification_logs` (histori dibersihkan)
--

DROP TABLE IF EXISTS `face_verification_logs`;
CREATE TABLE `face_verification_logs` (
  `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id` bigint UNSIGNED NOT NULL,
  `predicted_user_id` bigint UNSIGNED DEFAULT NULL,
  `score` float DEFAULT NULL,
  `threshold` float DEFAULT NULL,
  `matched` tinyint(1) NOT NULL DEFAULT '0',
  `reason` varchar(40) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'OK',
  `source` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'api',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_fvl_user` (`user_id`),
  KEY `idx_fvl_predicted_user` (`predicted_user_id`),
  KEY `idx_fvl_time` (`created_at`),
  CONSTRAINT `face_verification_logs_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE,
  CONSTRAINT `face_verification_logs_predicted_user_id_foreign` FOREIGN KEY (`predicted_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;
