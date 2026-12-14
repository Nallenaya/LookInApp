-- LookInApp Database Dump
-- Compatible with MySQL 8.0+ / MariaDB / phpMyAdmin / Laravel
-- Generation Time: 2026-11-14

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

--
-- Dumping data for table `migrations`
--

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
(15, '2026_12_14_000000_create_face_service_tables', 1);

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
  KEY `sessions_last_activity_index` (`last_activity`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `users`
--

DROP TABLE IF EXISTS `users`;
CREATE TABLE `users` (
  `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT,
  `name` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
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
  UNIQUE KEY `users_email_unique` (`email`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `users`
-- Note: All user accounts have password: password123
--

INSERT INTO `users` (`id`, `name`, `email`, `email_verified_at`, `password`, `role`, `remember_token`, `created_at`, `updated_at`, `is_active`, `employee_id`, `phone`, `division`, `position`, `address`, `gender`, `birth_date`, `joined_date`, `shift_time`, `branch`, `avatar`, `face_depan`, `face_samping_kiri`, `face_samping_kanan`, `face_menunduk`, `face_menengadah`, `face_embedding`, `face_enrolled_at`, `is_face_registered`) VALUES
(1, 'Jane Cooper', 'admin@lookin.com', NULL, '$2y$12$W4/.5uilGFhWoMKN85a9lefoHzMVQhshvr7aJHa8IdL.Xidcc2tuC', 'admin', NULL, '2026-10-31 05:03:20', '2026-11-02 15:47:21', 1, '20210000', '081298765430', 'Manajemen', 'Administrator', 'Jl. Sudirman No. 45, Jakarta Pusat', 'Perempuan', '1995-04-12', '2020-06-25', '08:00:00 - 17:00:00', 'Jakarta', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0),
(2, 'HRD LookIn', 'hrd@lookin.com', NULL, '$2y$12$W4/.5uilGFhWoMKN85a9lefoHzMVQhshvr7aJHa8IdL.Xidcc2tuC', 'hrd', NULL, '2026-10-31 05:03:20', '2026-11-02 15:47:21', 1, 'HR-001', '081122334455', 'Human Resources', 'HR Manager', 'Jakarta Selatan', 'Perempuan', '1992-05-14', '2021-01-10', '08:00:00 - 17:00:00', 'Jakarta', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0),
(3, 'Khanza Nibras', 'karyawan@lookin.com', NULL, '$2y$12$W4/.5uilGFhWoMKN85a9lefoHzMVQhshvr7aJHa8IdL.Xidcc2tuC', 'karyawan', NULL, '2026-10-31 05:03:20', '2026-11-02 15:47:22', 1, 'K-002', '081345678912', 'Divisi Desain', 'UI/UX Designer', 'Yogyakarta', 'Perempuan', '2000-02-18', '2023-01-10', '09:00:00 - 18:00:00', 'Yogyakarta', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0),
(4, 'Aldo Saputra', 'mas@example.com', NULL, '$2y$12$W4/.5uilGFhWoMKN85a9lefoHzMVQhshvr7aJHa8IdL.Xidcc2tuC', 'karyawan', NULL, '2026-11-02 15:16:20', '2026-11-03 05:53:06', 1, 'K-086', '081234567890', 'Divisi IT', 'Programmer', 'Solo', 'Laki-Laki', '1998-03-22', '2022-03-01', '08:00:00 - 17:00:00', 'Solo', NULL, 'faces/xUdKZYLWG3DWeQXMj3nXVwUf8FC2dKLlbtxxIJ3G.png', NULL, NULL, NULL, NULL, NULL, '2026-11-03 05:53:06', 1),
(5, 'Mochammad Elang', 'elang@example.com', NULL, '$2y$12$W4/.5uilGFhWoMKN85a9lefoHzMVQhshvr7aJHa8IdL.Xidcc2tuC', 'karyawan', NULL, '2026-11-02 15:16:20', '2026-11-02 15:47:22', 1, 'K-001', '081298765431', 'Divisi Operasional', 'Staff Operasional', 'Semarang', 'Laki-Laki', '1999-07-15', '2022-06-15', '08:00:00 - 17:00:00', 'Semarang', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0),
(6, 'Nallenaya Ilham', 'ilham@example.com', NULL, '$2y$12$W4/.5uilGFhWoMKN85a9lefoHzMVQhshvr7aJHa8IdL.Xidcc2tuC', 'karyawan', NULL, '2026-11-02 15:16:21', '2026-11-02 15:47:22', 1, 'K-003', '081398761234', 'Divisi IT', 'Mobile Developer', 'Bandung', 'Laki-Laki', '1997-11-20', '2021-08-01', '08:00:00 - 17:00:00', 'Bandung', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0),
(7, 'Mohamad Rahmat', 'rahmat@example.com', NULL, '$2y$12$W4/.5uilGFhWoMKN85a9lefoHzMVQhshvr7aJHa8IdL.Xidcc2tuC', 'karyawan', NULL, '2026-11-02 15:16:21', '2026-11-02 15:47:22', 1, 'K-004', '081277665544', 'Divisi HRD', 'Recruiter', 'Surabaya', 'Laki-Laki', '1995-09-09', '2020-11-15', '08:00:00 - 17:00:00', 'Surabaya', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0),
(8, 'Faudhan Adzin', 'faudhan@example.com', NULL, '$2y$12$W4/.5uilGFhWoMKN85a9lefoHzMVQhshvr7aJHa8IdL.Xidcc2tuC', 'karyawan', NULL, '2026-11-02 15:16:21', '2026-11-02 15:47:22', 1, 'K-005', '081266554433', 'Divisi Marketing', 'SEO Specialist', 'Jakarta Barat', 'Laki-Laki', '1996-04-12', '2022-01-20', '09:00:00 - 18:00:00', 'Jakarta', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0),
(9, 'Reza Pratama', 'reza@example.com', NULL, '$2y$12$W4/.5uilGFhWoMKN85a9lefoHzMVQhshvr7aJHa8IdL.Xidcc2tuC', 'karyawan', NULL, '2026-11-02 15:16:22', '2026-11-02 15:47:23', 1, 'K-006', '081255443322', 'Divisi Keuangan', 'Akuntan', 'Solo', 'Laki-Laki', '1994-12-05', '2019-09-01', '08:00:00 - 17:00:00', 'Solo', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0),
(10, 'Andi Saputra', 'andi@example.com', NULL, '$2y$12$W4/.5uilGFhWoMKN85a9lefoHzMVQhshvr7aJHa8IdL.Xidcc2tuC', 'karyawan', NULL, '2026-11-02 15:16:22', '2026-11-06 08:51:39', 1, 'KRY001', '081211223344', 'Divisi IT', 'Backend Developer', 'Jakarta Selatan', 'Laki-Laki', '1996-08-10', '2021-04-01', '08:00:00 - 17:00:00', 'Jakarta', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0),
(11, 'Budi Santoso', 'budi@example.com', NULL, '$2y$12$W4/.5uilGFhWoMKN85a9lefoHzMVQhshvr7aJHa8IdL.Xidcc2tuC', 'karyawan', NULL, '2026-11-02 15:16:22', '2026-11-02 15:47:23', 1, 'KRY002', '081233445566', 'Divisi Operasional', 'Field Officer', 'Tangerang', 'Laki-Laki', '1993-10-30', '2020-02-15', '08:00:00 - 17:00:00', 'Jakarta', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0),
(12, 'Yogi Prasetyo', 'yogi@example.com', NULL, '$2y$12$W4/.5uilGFhWoMKN85a9lefoHzMVQhshvr7aJHa8IdL.Xidcc2tuC', 'karyawan', NULL, '2026-11-02 15:16:22', '2026-11-02 15:47:23', 1, 'K-008', '081244556677', 'Divisi Marketing', 'Content Creator', 'Malang', 'Laki-Laki', '2001-01-25', '2023-05-01', '09:00:00 - 18:00:00', 'Surabaya', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0),
(13, 'Arifin Pratama', 'arifin@example.com', NULL, '$2y$12$W4/.5uilGFhWoMKN85a9lefoHzMVQhshvr7aJHa8IdL.Xidcc2tuC', 'karyawan', NULL, '2026-11-02 15:16:23', '2026-11-02 15:47:23', 1, 'K-009', '081255667788', 'Divisi IT', 'Quality Assurance', 'Bogor', 'Laki-Laki', '1997-06-14', '2022-07-01', '08:00:00 - 17:00:00', 'Jakarta', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0),
(14, 'Bayu Nugroho', 'bayu@example.com', NULL, '$2y$12$W4/.5uilGFhWoMKN85a9lefoHzMVQhshvr7aJHa8IdL.Xidcc2tuC', 'karyawan', NULL, '2026-11-02 15:16:23', '2026-11-02 15:47:24', 1, 'K-010', '081266778899', 'Divisi Logistik', 'Inventory Specialist', 'Bekasi', 'Laki-Laki', '1995-03-19', '2021-10-10', '08:00:00 - 17:00:00', 'Jakarta', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0),
(15, 'Siti Rahma', 'siti@example.com', NULL, '$2y$12$W4/.5uilGFhWoMKN85a9lefoHzMVQhshvr7aJHa8IdL.Xidcc2tuC', 'karyawan', NULL, '2026-11-03 06:05:25', '2026-11-03 06:05:25', 1, 'K-011', '081288990011', 'Divisi Desain', 'Graphic Designer', 'Jalan Malioboro No. 12, Yogyakarta', 'Perempuan', '1999-09-15', '2023-03-01', '09:00:00 - 18:00:00', 'Yogyakarta', NULL, 'assets/design/face-depan.png', 'assets/design/face-samping-kiri.png', 'assets/design/face-samping-kanan.png', 'assets/design/face-menunduk.png', 'assets/design/face-menengadah.png', NULL, '2026-11-03 06:05:25', 1);

-- --------------------------------------------------------

--
-- Table structure for table `presensis`
--

DROP TABLE IF EXISTS `presensis`;
CREATE TABLE `presensis` (
  `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id` bigint UNSIGNED NOT NULL,
  `tanggal` date NOT NULL,
  `jam_masuk` time NOT NULL,
  `foto_masuk` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `similarity_masuk` decimal(5,2) DEFAULT NULL,
  `jam_pulang` time DEFAULT NULL,
  `foto_pulang` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `similarity_pulang` decimal(5,2) DEFAULT NULL,
  `status` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'bekerja',
  `jam_mulai_istirahat` time DEFAULT NULL,
  `jam_selesai_istirahat` time DEFAULT NULL,
  `total_istirahat_detik` int UNSIGNED NOT NULL DEFAULT '0',
  `device_info` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `presensis_user_id_tanggal_unique` (`user_id`,`tanggal`),
  CONSTRAINT `presensis_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `presensis`
--

INSERT INTO `presensis` (`id`, `user_id`, `tanggal`, `jam_masuk`, `foto_masuk`, `similarity_masuk`, `jam_pulang`, `foto_pulang`, `similarity_pulang`, `status`, `jam_mulai_istirahat`, `jam_selesai_istirahat`, `total_istirahat_detik`, `device_info`, `created_at`, `updated_at`) VALUES
(1, 3, '2026-11-02', '08:55:00', 'presensi/sample.jpg', 98.50, '18:05:00', 'presensi/sample.jpg', 97.80, 'selesai', '12:00:00', '13:00:00', 3600, 'Android Mobile / Chrome 120.0', '2026-11-02 01:55:00', '2026-11-02 11:05:00'),
(2, 4, '2026-11-02', '07:58:00', 'presensi/sample.jpg', 96.20, '17:02:00', 'presensi/sample.jpg', 95.90, 'selesai', NULL, NULL, 0, 'Android Mobile', '2026-11-02 00:58:00', '2026-11-02 10:02:00'),
(3, 5, '2026-11-02', '08:00:00', 'presensi/sample.jpg', 99.10, '17:00:00', 'presensi/sample.jpg', 98.40, 'selesai', NULL, NULL, 0, 'iOS Mobile', '2026-11-02 01:00:00', '2026-11-02 10:00:00'),
(4, 6, '2026-11-02', '08:10:00', 'presensi/sample.jpg', 94.75, '17:15:00', 'presensi/sample.jpg', 96.00, 'selesai', NULL, NULL, 0, 'Android Mobile', '2026-11-02 01:10:00', '2026-11-02 10:15:00'),
(5, 10, '2026-11-02', '08:02:00', 'presensi/sample.jpg', 97.40, '17:05:00', 'presensi/sample.jpg', 97.10, 'selesai', NULL, NULL, 0, 'Android Mobile', '2026-11-02 01:02:00', '2026-11-02 10:05:00'),
(6, 12, '2026-11-02', '08:50:00', 'presensi/sample.jpg', 95.80, '18:00:00', 'presensi/sample.jpg', 96.50, 'selesai', NULL, NULL, 0, 'iOS Mobile', '2026-11-02 01:50:00', '2026-11-02 11:00:00'),
(7, 13, '2026-11-02', '07:55:00', 'presensi/sample.jpg', 98.00, '17:00:00', 'presensi/sample.jpg', 98.20, 'selesai', NULL, NULL, 0, 'Android Mobile', '2026-11-02 00:55:00', '2026-11-02 10:00:00'),
(8, 14, '2026-11-02', '08:05:00', 'presensi/sample.jpg', 96.90, '17:10:00', 'presensi/sample.jpg', 97.00, 'selesai', NULL, NULL, 0, 'Android Mobile', '2026-11-02 01:05:00', '2026-11-02 10:10:00'),
(9, 3, '2026-11-03', '08:50:00', 'presensi/sample.jpg', 97.80, '18:10:00', 'presensi/sample.jpg', 98.10, 'selesai', '12:05:00', '13:00:00', 3300, 'Android Mobile / Chrome 120.0', '2026-11-03 01:50:00', '2026-11-03 11:10:00'),
(10, 4, '2026-11-03', '08:00:00', 'presensi/sample.jpg', 96.00, '17:00:00', 'presensi/sample.jpg', 95.70, 'selesai', NULL, NULL, 0, 'Android Mobile', '2026-11-03 01:00:00', '2026-11-03 10:00:00'),
(11, 10, '2026-11-03', '07:58:00', 'presensi/sample.jpg', 97.20, '17:00:00', 'presensi/sample.jpg', 96.80, 'selesai', NULL, NULL, 0, 'Android Mobile', '2026-11-03 00:58:00', '2026-11-03 10:00:00'),
(12, 1, '2026-11-03', '08:00:00', NULL, NULL, '17:00:00', NULL, NULL, 'selesai', '12:00:00', '13:00:00', 3600, 'Web Browser', '2026-11-03 01:00:00', '2026-11-03 10:00:00'),
(13, 3, '2026-11-06', '08:45:00', 'presensi/sample.jpg', 98.20, '18:00:00', 'presensi/sample.jpg', 97.90, 'selesai', '12:00:00', '13:00:00', 3600, 'Android Mobile / Chrome 120.0', '2026-11-06 01:45:00', '2026-11-06 11:00:00'),
(14, 4, '2026-11-06', '08:00:00', 'presensi/sample.jpg', 96.50, '17:00:00', 'presensi/sample.jpg', 96.10, 'selesai', NULL, NULL, 0, 'Android Mobile', '2026-11-06 01:00:00', '2026-11-06 10:00:00'),
(15, 5, '2026-11-06', '08:05:00', 'presensi/sample.jpg', 98.70, '17:10:00', 'presensi/sample.jpg', 98.30, 'selesai', NULL, NULL, 0, 'iOS Mobile', '2026-11-06 01:05:00', '2026-11-06 10:10:00'),
(16, 10, '2026-11-06', '07:50:00', 'presensi/sample.jpg', 97.50, '17:00:00', 'presensi/sample.jpg', 97.30, 'selesai', NULL, NULL, 0, 'Android Mobile', '2026-11-06 00:50:00', '2026-11-06 10:00:00'),
(17, 3, '2026-11-09', '08:52:00', 'presensi/sample.jpg', 98.90, '18:05:00', 'presensi/sample.jpg', 98.50, 'selesai', '12:00:00', '13:00:00', 3600, 'Android Mobile / Chrome 120.0', '2026-11-09 01:52:00', '2026-11-09 11:05:00'),
(18, 4, '2026-11-09', '08:00:00', 'presensi/sample.jpg', 96.80, '17:00:00', 'presensi/sample.jpg', 96.40, 'selesai', NULL, NULL, 0, 'Android Mobile', '2026-11-09 01:00:00', '2026-11-09 10:00:00'),
(19, 10, '2026-11-09', '07:55:00', 'presensi/sample.jpg', 97.60, '17:02:00', 'presensi/sample.jpg', 97.40, 'selesai', NULL, NULL, 0, 'Android Mobile', '2026-11-09 00:55:00', '2026-11-09 10:02:00'),
(20, 3, '2026-11-13', '08:58:00', 'presensi/sample.jpg', 99.00, '18:02:00', 'presensi/sample.jpg', 98.80, 'selesai', '12:00:00', '13:00:00', 3600, 'Android Mobile / Chrome 120.0', '2026-11-13 01:58:00', '2026-11-13 11:02:00'),
(21, 4, '2026-11-13', '08:00:00', 'presensi/sample.jpg', 96.70, '17:00:00', 'presensi/sample.jpg', 96.50, 'selesai', NULL, NULL, 0, 'Android Mobile', '2026-11-13 01:00:00', '2026-11-13 10:00:00'),
(22, 10, '2026-11-13', '07:50:00', 'presensi/sample.jpg', 97.80, '17:00:00', 'presensi/sample.jpg', 97.50, 'selesai', NULL, NULL, 0, 'Android Mobile', '2026-11-13 00:50:00', '2026-11-13 10:00:00'),
(23, 3, '2026-11-14', '08:50:00', 'presensi/sample.jpg', 98.60, NULL, NULL, NULL, 'bekerja', NULL, NULL, 0, 'Android Mobile / Chrome 120.0', '2026-11-14 01:50:00', '2026-11-14 01:50:00'),
(24, 4, '2026-11-14', '08:00:00', 'presensi/sample.jpg', 96.30, NULL, NULL, NULL, 'bekerja', NULL, NULL, 0, 'Android Mobile', '2026-11-14 01:00:00', '2026-11-14 01:00:00'),
(25, 5, '2026-11-14', '08:05:00', 'presensi/sample.jpg', 99.20, NULL, NULL, NULL, 'bekerja', NULL, NULL, 0, 'iOS Mobile', '2026-11-14 01:05:00', '2026-11-14 01:05:00'),
(26, 10, '2026-11-14', '07:55:00', 'presensi/sample.jpg', 97.90, NULL, NULL, NULL, 'bekerja', NULL, NULL, 0, 'Android Mobile', '2026-11-14 00:55:00', '2026-11-14 00:55:00');

-- --------------------------------------------------------

--
-- Table structure for table `face_recognition_logs`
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

--
-- Dumping data for table `face_recognition_logs`
--

INSERT INTO `face_recognition_logs` (`id`, `user_id`, `presensi_id`, `action_type`, `image_path`, `similarity_score`, `is_matched`, `confidence`, `face_landmarks`, `device_info`, `ip_address`, `created_at`, `updated_at`) VALUES
(1, 3, 23, 'attendance', 'presensi/sample.jpg', 98.60, 1, 0.9860, '{\"box\": [120, 140, 280, 310], \"landmarks\": [[150, 180], [210, 180], [180, 220], [160, 260], [200, 260]]}', 'Android Mobile / Chrome 120.0', '192.168.1.105', '2026-11-14 01:50:00', '2026-11-14 01:50:00'),
(2, 4, 24, 'attendance', 'presensi/sample.jpg', 96.30, 1, 0.9630, '{\"box\": [115, 135, 275, 305], \"landmarks\": [[148, 175], [208, 175], [178, 215], [158, 255], [198, 255]]}', 'Android Mobile', '192.168.1.110', '2026-11-14 01:00:00', '2026-11-14 01:00:00'),
(3, 3, NULL, 'enrollment', 'faces/3/depan.jpg', 99.80, 1, 0.9980, '{\"box\": [100, 120, 300, 320], \"enrolled_poses\": [\"depan\", \"kiri\", \"kanan\", \"menunduk\", \"menengadah\"]}', 'Web Enrollment', '127.0.0.1', '2026-11-01 02:00:00', '2026-11-01 02:00:00');

-- --------------------------------------------------------

--
-- Table structure for table `employee_requests`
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

--
-- Dumping data for table `employee_requests`
--

INSERT INTO `employee_requests` (`id`, `user_id`, `type`, `start_date`, `end_date`, `start_time`, `end_time`, `reason`, `attachment`, `attachment_original_name`, `attachment_size`, `status`, `reviewed_by`, `reviewed_at`, `reviewer_note`, `created_at`, `updated_at`) VALUES
(1, 3, 'cuti', '2026-11-20', '2026-11-22', NULL, NULL, 'Acara keluarga di luar kota', 'attachments/surat_permohonan_cuti.pdf', 'Surat_Permohonan_Cuti_Keluarga.pdf', 245760, 'approved', 2, '2026-11-10 03:00:00', 'Disetujui. Harap selesaikan serah terima tugas sebelum cuti.', '2026-11-09 02:15:00', '2026-11-10 03:00:00'),
(2, 6, 'izin', '2026-11-16', '2026-11-16', NULL, NULL, 'Urusan administrasi kependudukan', 'attachments/surat_pengantar_kelurahan.pdf', 'Surat_Pengantar_Kelurahan.pdf', 183200, 'pending', NULL, NULL, NULL, '2026-11-12 04:30:00', '2026-11-12 04:30:00'),
(3, 7, 'sakit', '2026-11-14', '2026-11-15', NULL, NULL, 'Demam dan flu bergejala, istirahat dokter', 'attachments/surat_dokter_sample.pdf', 'Surat_Keterangan_Dokter_Klinik_Medika.pdf', 312450, 'approved', 2, '2026-11-14 02:00:00', 'Lekas sembuh. Lampirkan surat dokter saat kembali masuk.', '2026-11-14 01:10:00', '2026-11-14 02:00:00'),
(4, 3, 'lembur', '2026-11-13', '2026-11-13', '18:00:00', '21:00:00', 'Finalisasi revisi desain UI mobile app LookIn', NULL, NULL, NULL, 'approved', 2, '2026-11-13 10:00:00', 'Disetujui, koordinasi dengan tim mobile.', '2026-11-13 08:30:00', '2026-11-13 10:00:00'),
(5, 8, 'cuti', '2026-11-25', '2026-11-27', NULL, NULL, 'Cuti tahunan keperluan pribadi', 'attachments/formulir_cuti_tahunan.pdf', 'Formulir_Cuti_Tahunan_2026.pdf', 154200, 'pending', NULL, NULL, NULL, '2026-11-14 03:15:00', '2026-11-14 03:15:00'),
(6, 12, 'izin', '2026-11-10', '2026-11-10', NULL, NULL, 'Menghadiri wisuda adik kandung', 'attachments/undangan_wisuda.pdf', 'Undangan_Wisuda_Sarjana.pdf', 421090, 'rejected', 2, '2026-11-09 08:00:00', 'Mohon maaf, pada tanggal tersebut sedang ada event besar divisi.', '2026-11-08 05:20:00', '2026-11-09 08:00:00'),
(7, 3, 'sakit', '2026-11-04', '2026-11-05', NULL, NULL, 'Flu dan demam tinggi', 'attachments/surat_sakit_puskesmas.pdf', 'Surat_Sakit_Puskesmas.pdf', 198000, 'approved', 2, '2026-11-04 02:00:00', 'Disetujui, istirahat cukup.', '2026-11-03 23:40:00', '2026-11-04 02:00:00'),
(8, 3, 'cuti', '2026-11-14', '2026-11-16', NULL, NULL, 'iyaa', 'attachments/surat_dokter_sample.pdf', 'Surat_Keterangan_Dokter_sample.pdf', 256120, 'pending', NULL, NULL, NULL, '2026-11-14 04:55:00', '2026-11-14 04:55:00'),
(9, 3, 'izin', '2026-11-14', '2026-11-16', NULL, NULL, 'cihuy', 'attachments/surat_izin_keperluan_mendesak.pdf', 'Surat_Izin_Keperluan_Mendesak.pdf', 189400, 'pending', NULL, NULL, NULL, '2026-11-14 04:34:00', '2026-11-14 04:34:00');

-- --------------------------------------------------------

--
-- Table structure for table `face_photos` (face_service)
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
  UNIQUE KEY `uq_fp_path` (`image_path`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `face_models` (face_service)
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

-- --------------------------------------------------------

--
-- Table structure for table `face_verification_logs` (face_service)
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
  KEY `idx_fvl_time` (`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;
