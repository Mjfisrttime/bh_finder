-- phpMyAdmin SQL Dump
-- version 5.2.2
-- https://www.phpmyadmin.net/
--
-- Host: localhost:3306
-- Generation Time: Feb 21, 2026 at 06:37 AM
-- Server version: 9.3.0
-- PHP Version: 7.4.9

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Database: `bh_finder`
--

-- --------------------------------------------------------

--
-- Table structure for table `boarding_houses`
--

CREATE TABLE `boarding_houses` (
  `id` int NOT NULL,
  `owner_id` int NOT NULL,
  `name` varchar(200) NOT NULL,
  `address` text NOT NULL,
  `city` varchar(100) NOT NULL,
  `barangay` varchar(100) DEFAULT NULL,
  `description` text,
  `contact_number` varchar(11) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `latitude` decimal(10,8) DEFAULT NULL,
  `longitude` decimal(11,8) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Dumping data for table `boarding_houses`
--

INSERT INTO `boarding_houses` (`id`, `owner_id`, `name`, `address`, `city`, `barangay`, `description`, `contact_number`, `created_at`, `updated_at`, `latitude`, `longitude`) VALUES
(1, 2, 'Sunshine Dormitory1', '123 Rizal Street', 'San Miguel', 'Poblacion', 'Cozy boarding house near schools', '09171234567', '2025-10-08 03:15:39', '2025-11-05 05:23:25', 9.06580000, 126.19790000),
(2, 2, 'Homestead Apartments', '456 Bonifacio Ave', 'San Miguel', 'San Roque', 'Affordable rooms with amenities', '09171234567', '2025-10-08 03:15:39', '2025-11-05 05:23:25', 9.06580000, 126.19790000),
(3, 2, 'Student Haven', '789 Mabini St', 'Tandag City', 'Centro', 'Perfect for students, near university', '09171234567', '2025-10-08 03:15:39', '2025-11-05 05:23:25', 9.33730000, 126.24260000),
(4, 3, 'Cozy Nest Boarding House', '321 Luna Street', 'San Miguel', 'San Vicente', 'Quiet neighborhood, family-friendly', '09189876543', '2025-10-08 03:15:39', '2025-11-05 05:23:25', 9.06580000, 126.19790000),
(5, 3, 'Urban Stay Residences', '654 Quezon Boulevard', 'Tandag City', 'Poblacion', 'Modern rooms with WiFi and AC', '09189876543', '2025-10-08 03:15:39', '2025-11-05 05:23:25', 9.33730000, 126.24260000),
(6, 4, 'Budget Inn', '987 Del Pilar St', 'San Miguel', 'Poblacion', 'Cheapest rooms in town', '09191122334', '2025-10-08 03:15:39', '2025-11-05 05:23:25', 9.06580000, 126.19790000),
(7, 4, 'Premium Suites BH', '147 Aguinaldo Ave', 'Tandag City', 'San Agustin', 'Luxury boarding house with all amenities', '09191122334', '2025-10-08 03:15:39', '2025-11-05 05:23:25', 9.33730000, 126.24260000),
(16, 5, 'Legend123', 'P-1, Bolhoon san miguel', 'San Miguel', 'Poblacion', 'Nice House', '09213491044', '2025-10-23 06:58:43', '2025-11-05 05:23:25', 9.06580000, 126.19790000),
(17, 5, 'New Bh', 'P-1, Bolhoon san miguel', 'Tandag City', 'Poblacion', '', '09213491044', '2025-11-01 11:50:12', '2025-11-05 05:23:25', 9.33730000, 126.24260000),
(18, 5, 'Legend123', 'P-1, Bolhoon san miguel', 'San Miguel', 'Poblacion', 'sadasd', '09213491044', '2025-11-05 02:46:28', '2025-11-05 05:23:25', 9.06580000, 126.19790000),
(22, 5, 'Judyawon Boarding House', 'P-1, Bolhoon san miguel', 'San Miguel', 'Bolhoon', 'saads', '09213491044', '2025-11-05 03:23:01', '2025-11-05 05:19:39', 9.06690560, 126.19612160),
(23, 5, 'New Bh', 'P-1, Bolhoon san miguel', 'Tandag City', 'Bolhoon', 'handsome like me', '09213491044', '2025-11-19 07:00:32', '2025-11-19 07:00:32', 8.86370264, 125.97390407),
(24, 9, 'Legend1235', 'P-1, Bolhoon san miguel', 'San Miguel', 'Bolhoon', 'Nice view', '09213491044', '2025-11-26 02:43:59', '2025-11-26 02:43:59', 8.86302090, 125.97386240),
(25, 11, 'santillan bh', 'p-1, mate SFADS', 'Other', 'Mate', 'unahan sa manga', '09304166014', '2025-11-28 09:58:19', '2025-11-28 09:58:19', 9.04030190, 126.21610480),
(26, 12, 'MJX\'s Team', 'bolhoon, s.d.s', 'Tandag City', 'mabua', '1213', '09123456789', '2025-12-17 20:21:05', '2025-12-17 20:21:05', 9.07004660, 126.20351050),
(27, 12, 'MJX\'s Team11', 'San Miguel, Surigao del Sur, Caraga, Philippines', 'San Miguel', 'bolhoon', 'aasfaf', '09123456789', '2025-12-18 02:49:35', '2025-12-18 02:49:35', 8.93206100, 126.03855900),
(28, 5, 'Judyawon Boarding House123', 'P-1, Bolhoon san miguel', 'San Miguel', 'Bolhoon', 'sasd', '09213491044', '2025-12-18 05:30:06', '2025-12-18 05:30:06', 8.86289560, 125.97398807);

-- --------------------------------------------------------

--
-- Table structure for table `model_training_log`
--

CREATE TABLE `model_training_log` (
  `id` int NOT NULL,
  `city` varchar(100) NOT NULL,
  `samples_used` int NOT NULL,
  `final_error` decimal(10,6) DEFAULT NULL,
  `iterations` int DEFAULT NULL,
  `trained_at` datetime DEFAULT CURRENT_TIMESTAMP,
  `tier` enum('LOW','MID','HIGH') DEFAULT NULL,
  `model_type` enum('LEGACY','TIERED','HYBRID') DEFAULT 'TIERED'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Dumping data for table `model_training_log`
--

INSERT INTO `model_training_log` (`id`, `city`, `samples_used`, `final_error`, `iterations`, `trained_at`, `tier`, `model_type`) VALUES
(1, 'San Miguel', 36, 0.002800, 200, '2025-12-15 19:42:31', NULL, 'TIERED'),
(2, 'Tandag City', 29, 0.001700, 200, '2025-12-15 19:42:32', NULL, 'TIERED'),
(3, 'San Miguel', 36, 0.002800, 200, '2025-12-15 20:32:31', NULL, 'TIERED'),
(4, 'San Miguel', 32, 0.002700, 200, '2025-12-15 20:32:31', 'MID', 'TIERED'),
(5, 'Tandag City', 29, 0.001700, 200, '2025-12-15 20:32:31', NULL, 'TIERED'),
(6, 'Tandag City', 28, 0.001800, 200, '2025-12-15 20:32:31', 'MID', 'TIERED'),
(7, 'San Miguel', 36, 0.002800, 200, '2025-12-15 20:42:21', NULL, 'TIERED'),
(8, 'San Miguel', 32, 0.002100, 200, '2025-12-15 20:42:21', 'MID', 'TIERED'),
(9, 'Tandag City', 29, 0.001700, 200, '2025-12-15 20:42:21', NULL, 'TIERED'),
(10, 'Tandag City', 28, 0.001500, 200, '2025-12-15 20:42:21', 'MID', 'TIERED'),
(11, 'San Miguel', 36, 0.002800, 200, '2025-12-15 20:46:41', NULL, 'TIERED'),
(12, 'San Miguel', 36, 0.002800, 200, '2025-12-16 09:01:19', NULL, 'TIERED'),
(13, 'Tandag City', 29, 0.001700, 200, '2025-12-16 09:05:16', NULL, 'TIERED'),
(14, 'Tandag City', 29, 0.001700, 200, '2025-12-16 09:11:29', NULL, 'TIERED'),
(15, 'Tandag City', 29, 0.001700, 200, '2025-12-16 09:11:49', NULL, 'TIERED'),
(16, 'Tandag City', 29, 0.001700, 200, '2025-12-16 09:12:37', NULL, 'TIERED'),
(17, 'Tandag City', 29, 0.001700, 200, '2025-12-16 09:18:01', NULL, 'TIERED'),
(18, 'Tandag City', 29, 0.001700, 200, '2025-12-16 09:18:04', NULL, 'TIERED'),
(19, 'Tandag City', 29, 0.001700, 200, '2025-12-16 09:24:12', NULL, 'TIERED'),
(20, 'San Miguel', 36, 0.002800, 200, '2025-12-16 22:18:32', NULL, 'TIERED'),
(21, 'San Miguel', 36, 0.002800, 200, '2025-12-16 22:38:56', NULL, 'TIERED'),
(22, 'San Miguel', 32, 0.001700, 200, '2025-12-16 23:36:30', 'MID', 'TIERED'),
(23, 'Tandag City', 28, 0.001200, 200, '2025-12-16 23:36:30', 'MID', 'TIERED'),
(24, 'San Miguel', 36, 0.002800, 200, '2025-12-17 13:23:57', NULL, 'TIERED'),
(25, 'San Miguel', 37, 0.002700, 200, '2025-12-17 13:24:41', NULL, 'TIERED'),
(26, 'San Miguel', 37, 0.002700, 200, '2025-12-17 14:43:34', NULL, 'TIERED'),
(27, 'San Miguel', 37, 0.002700, 200, '2025-12-17 15:14:56', NULL, 'TIERED'),
(28, 'Tandag City', 29, 0.001700, 200, '2025-12-17 15:17:59', NULL, 'TIERED'),
(29, 'Tandag City', 29, 0.001700, 200, '2025-12-17 15:22:03', NULL, 'TIERED'),
(30, 'Tandag City', 30, 0.001800, 200, '2025-12-17 15:22:47', NULL, 'TIERED'),
(31, 'Tandag City', 30, 0.001800, 200, '2025-12-17 15:24:54', NULL, 'TIERED'),
(32, 'Tandag City', 31, 0.001800, 200, '2025-12-17 15:24:58', NULL, 'TIERED'),
(33, 'Tandag City', 31, 0.001800, 200, '2025-12-17 15:28:26', NULL, 'TIERED'),
(34, 'Tandag City', 32, 0.001700, 200, '2025-12-17 15:28:30', NULL, 'TIERED'),
(35, 'Tandag City', 29, 0.001700, 200, '2025-12-17 15:34:46', NULL, 'TIERED'),
(36, 'Tandag City', 30, 0.001700, 200, '2025-12-17 15:34:50', NULL, 'TIERED'),
(37, 'San Miguel', 36, 0.002800, 200, '2025-12-17 15:46:47', NULL, 'TIERED'),
(38, 'San Miguel', 37, 0.002700, 200, '2025-12-17 15:46:51', NULL, 'TIERED'),
(39, 'Tandag City', 29, 0.001700, 200, '2025-12-17 15:48:11', NULL, 'TIERED'),
(40, 'Tandag City', 30, 0.001800, 200, '2025-12-17 15:48:16', NULL, 'TIERED'),
(41, 'Tandag City', 30, 0.001900, 200, '2025-12-17 15:55:57', NULL, 'TIERED'),
(42, 'Tandag City', 30, 0.001800, 200, '2025-12-17 15:59:07', NULL, 'TIERED'),
(43, 'San Miguel', 36, 0.002800, 200, '2025-12-17 20:50:25', NULL, 'LEGACY'),
(44, 'Tandag City', 30, 0.001800, 200, '2025-12-17 21:09:45', NULL, 'LEGACY'),
(45, 'Tandag City', 30, 0.001800, 200, '2025-12-18 03:55:04', NULL, 'LEGACY'),
(46, 'San Miguel', 36, 0.002800, 200, '2025-12-18 05:17:06', NULL, 'LEGACY'),
(47, 'San Miguel', 36, 0.002800, 200, '2025-12-18 05:23:00', NULL, 'LEGACY'),
(48, 'Tandag City', 30, 0.001800, 200, '2025-12-18 05:25:34', NULL, 'LEGACY'),
(49, 'Tandag City', 31, 0.001800, 200, '2025-12-18 05:26:24', NULL, 'LEGACY'),
(50, 'San Miguel', 36, 0.002800, 200, '2025-12-18 13:16:01', NULL, 'LEGACY'),
(51, 'San Miguel', 37, 0.002700, 200, '2025-12-18 13:19:14', NULL, 'LEGACY'),
(52, 'San Miguel', 38, 0.002700, 200, '2025-12-18 13:19:16', NULL, 'LEGACY'),
(53, 'San Miguel', 38, 0.002700, 200, '2025-12-18 13:22:13', NULL, 'LEGACY'),
(54, 'Tandag City', 31, 0.001800, 200, '2025-12-18 13:23:04', NULL, 'LEGACY'),
(55, 'Tandag City', 32, 0.001800, 200, '2025-12-18 13:23:14', NULL, 'LEGACY'),
(56, 'San Miguel', 38, 0.002700, 200, '2025-12-18 13:23:37', NULL, 'LEGACY'),
(57, 'San Miguel', 38, 0.002700, 200, '2025-12-18 18:06:10', NULL, 'LEGACY'),
(58, 'San Miguel', 38, 0.002700, 200, '2025-12-19 17:25:00', NULL, 'LEGACY'),
(59, 'San Miguel', 38, 0.002700, 200, '2025-12-30 11:09:25', NULL, 'LEGACY'),
(60, 'San Miguel', 38, 0.002700, 200, '2026-02-13 20:05:56', NULL, 'LEGACY');

-- --------------------------------------------------------

--
-- Table structure for table `model_weights`
--

CREATE TABLE `model_weights` (
  `city` varchar(100) NOT NULL,
  `w_budget` float DEFAULT '0',
  `w_wifi` float DEFAULT '0',
  `w_ac` float DEFAULT '0',
  `w_bathroom` float DEFAULT '0',
  `w_kitchen` float DEFAULT '0',
  `w_parking` float DEFAULT '0',
  `bias` float DEFAULT '0',
  `training_samples` int DEFAULT '0',
  `final_error` decimal(10,2) DEFAULT '0.00',
  `last_trained` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `model_weights_tiered`
--

CREATE TABLE `model_weights_tiered` (
  `city` varchar(100) NOT NULL,
  `tier` enum('LOW','MID','HIGH') NOT NULL,
  `w_budget` decimal(10,6) DEFAULT '0.000000',
  `w_wifi` decimal(10,6) DEFAULT '0.000000',
  `w_ac` decimal(10,6) DEFAULT '0.000000',
  `w_bathroom` decimal(10,6) DEFAULT '0.000000',
  `w_kitchen` decimal(10,6) DEFAULT '0.000000',
  `w_parking` decimal(10,6) DEFAULT '0.000000',
  `bias` decimal(10,6) DEFAULT '0.000000',
  `training_samples` int DEFAULT '0',
  `final_error` decimal(10,2) DEFAULT '0.00',
  `last_trained` datetime DEFAULT NULL,
  `model_version` varchar(20) DEFAULT 'v1'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Dumping data for table `model_weights_tiered`
--

INSERT INTO `model_weights_tiered` (`city`, `tier`, `w_budget`, `w_wifi`, `w_ac`, `w_bathroom`, `w_kitchen`, `w_parking`, `bias`, `training_samples`, `final_error`, `last_trained`, `model_version`) VALUES
('San Miguel', 'MID', 0.006498, 0.002508, 0.002505, 0.002587, 0.002439, 0.002349, 0.008633, 32, 0.00, '2025-12-16 23:36:30', 'v1'),
('Tandag City', 'MID', 0.004538, 0.001789, 0.001785, 0.001848, 0.001700, 0.001623, 0.006166, 28, 0.00, '2025-12-16 23:36:30', 'v1');

-- --------------------------------------------------------

--
-- Table structure for table `rooms`
--

CREATE TABLE `rooms` (
  `id` int NOT NULL,
  `bh_id` int NOT NULL,
  `room_number` varchar(20) NOT NULL,
  `price` decimal(10,2) NOT NULL,
  `capacity` int NOT NULL DEFAULT '1',
  `status` enum('available','occupied') NOT NULL DEFAULT 'available',
  `has_wifi` tinyint(1) DEFAULT '0',
  `has_ac` tinyint(1) DEFAULT '0',
  `has_bathroom` tinyint(1) DEFAULT '0',
  `has_kitchen` tinyint(1) DEFAULT '0',
  `has_parking` tinyint(1) DEFAULT '0',
  `description` text,
  `photo_filename` varchar(255) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Dumping data for table `rooms`
--

INSERT INTO `rooms` (`id`, `bh_id`, `room_number`, `price`, `capacity`, `status`, `has_wifi`, `has_ac`, `has_bathroom`, `has_kitchen`, `has_parking`, `description`, `photo_filename`, `created_at`, `updated_at`) VALUES
(1, 1, 'Room 101', 2500.00, 2, 'available', 1, 0, 1, 1, 0, 'Shared room with WiFi and kitchen access', NULL, '2025-10-08 03:15:39', '2025-10-08 03:15:39'),
(2, 1, 'Room 102', 3000.00, 1, 'available', 1, 1, 1, 1, 0, 'Single room with AC and private bathroom', NULL, '2025-10-08 03:15:39', '2025-10-08 03:15:39'),
(3, 1, 'Room 103', 2800.00, 2, 'occupied', 1, 0, 1, 1, 1, 'Shared room with parking space', NULL, '2025-10-08 03:15:39', '2025-10-08 03:15:39'),
(4, 2, 'Unit A', 3500.00, 1, 'available', 1, 1, 1, 1, 1, 'Fully furnished single unit', NULL, '2025-10-08 03:15:39', '2025-10-08 03:15:39'),
(5, 2, 'Unit B', 4000.00, 2, 'available', 1, 1, 1, 1, 1, 'Spacious unit for 2 persons', NULL, '2025-10-08 03:15:39', '2025-10-08 03:15:39'),
(6, 2, 'Unit C', 3200.00, 1, 'available', 1, 0, 1, 1, 0, 'Budget-friendly single room', NULL, '2025-10-08 03:15:39', '2025-10-08 03:15:39'),
(7, 3, 'Room 1A', 2000.00, 1, 'available', 1, 0, 0, 1, 0, 'Basic room near university', NULL, '2025-10-08 03:15:39', '2025-10-08 03:15:39'),
(8, 3, 'Room 1B', 2200.00, 1, 'available', 1, 0, 1, 1, 0, 'Room with private CR', NULL, '2025-10-08 03:15:39', '2025-10-08 03:15:39'),
(9, 3, 'Room 2A', 2500.00, 2, 'available', 1, 1, 1, 1, 0, 'Premium shared room with AC', NULL, '2025-10-08 03:15:39', '2025-10-08 03:15:39'),
(10, 4, 'Room A1', 2800.00, 1, 'available', 1, 0, 1, 1, 1, 'Quiet room with parking', NULL, '2025-10-08 03:15:39', '2025-10-08 03:15:39'),
(11, 4, 'Room A2', 3000.00, 1, 'available', 1, 1, 1, 1, 1, 'Room with all amenities', NULL, '2025-10-08 03:15:39', '2025-10-08 03:15:39'),
(12, 4, 'Room B1', 2600.00, 2, 'occupied', 1, 0, 1, 1, 0, 'Family room for 2 persons', NULL, '2025-10-08 03:15:39', '2025-10-08 03:15:39'),
(13, 5, 'Suite 201', 4500.00, 1, 'available', 1, 1, 1, 1, 1, 'Luxury single suite with all amenities', NULL, '2025-10-08 03:15:39', '2025-10-08 03:15:39'),
(14, 5, 'Suite 202', 5000.00, 2, 'available', 1, 1, 1, 1, 1, 'Premium suite for couples', NULL, '2025-10-08 03:15:39', '2025-10-08 03:15:39'),
(15, 5, 'Suite 203', 4200.00, 1, 'available', 1, 1, 1, 0, 1, 'Modern single room', NULL, '2025-10-08 03:15:39', '2025-10-08 03:15:39'),
(16, 6, 'Bed 1', 1500.00, 1, 'available', 0, 0, 0, 1, 0, 'Very affordable, shared facilities', NULL, '2025-10-08 03:15:39', '2025-10-08 03:15:39'),
(17, 6, 'Bed 2', 1800.00, 1, 'available', 1, 0, 0, 1, 0, 'Budget room with WiFi', NULL, '2025-10-08 03:15:39', '2025-10-08 03:15:39'),
(18, 6, 'Bed 3', 2000.00, 1, 'occupied', 1, 0, 1, 1, 0, 'Budget room with private CR', NULL, '2025-10-08 03:15:39', '2025-10-08 03:15:39'),
(19, 7, 'Deluxe 301', 6000.00, 1, 'available', 1, 1, 1, 1, 1, 'Top-tier luxury room', NULL, '2025-10-08 03:15:39', '2025-10-08 03:15:39'),
(20, 7, 'Deluxe 302', 6500.00, 2, 'available', 1, 1, 1, 1, 1, 'Premium suite for 2 with balcony', NULL, '2025-10-08 03:15:39', '2025-10-08 03:15:39'),
(21, 7, 'Standard 101', 5000.00, 1, 'available', 1, 1, 1, 1, 1, 'Standard luxury room', NULL, '2025-10-08 03:15:39', '2025-10-08 03:15:39'),
(34, 16, '1131', 2800.00, 12, 'available', 1, 0, 1, 0, 0, '', '1761363046_7ff042164d071523.png', '2025-10-24 03:55:35', '2025-11-01 10:55:00'),
(35, 16, '1', 1500.00, 1, 'available', 1, 1, 1, 0, 0, 'tyring', '1761997138_da04c9d5ec06e2d0.png', '2025-11-01 11:38:58', '2025-11-13 06:18:18'),
(36, 17, '12', 2500.00, 1, 'available', 1, 1, 0, 0, 0, 'trying one', '1761997836_313755aea0b6f824.png', '2025-11-01 11:50:36', '2025-11-01 11:50:36'),
(38, 22, 'Room 123', 2550.00, 2, 'occupied', 1, 1, 0, 0, 0, 'judyawon', '1763025485_6ffd6c2c25cea9da.png', '2025-11-13 09:18:05', '2025-12-17 19:57:17'),
(39, 23, '12', 1500.00, 1, 'available', 1, 1, 1, 0, 0, 'ashahda', '1764322846_f59075d6aa146825.png', '2025-11-28 09:40:46', '2025-11-28 09:40:46'),
(40, 25, '1', 1300.00, 6, 'occupied', 1, 0, 1, 1, 0, '', '1764323995_8c32e1a1cdd47e0a.png', '2025-11-28 09:59:55', '2025-11-28 09:59:55'),
(41, 23, 'room 124', 4000.00, 1, 'available', 1, 0, 1, 1, 1, 'not good', '1766001716_c87e344c4fac9bff.png', '2025-12-17 20:01:56', '2025-12-17 20:01:56'),
(42, 23, '1131', 3000.00, 1, 'available', 1, 1, 1, 0, 0, '123', '1766002245_5c81b40c8507aab0.jpg', '2025-12-17 20:10:45', '2025-12-17 20:10:45'),
(43, 26, 'A5', 5000.00, 1, 'available', 1, 1, 1, 1, 1, 'asads', '1766002922_ab4bd6a74cc08625.png', '2025-12-17 20:22:02', '2025-12-17 20:22:02'),
(44, 26, 'A5', 2550.00, 1, 'available', 1, 1, 0, 1, 1, 'raga', '1766003516_5d9c5668c4a2ccea.png', '2025-12-17 20:31:56', '2025-12-17 20:45:06'),
(45, 28, 'Room 123', 3000.00, 1, 'available', 1, 1, 1, 1, 1, 'fsfas', '1766035986_72d6a03428bf769c.png', '2025-12-18 05:33:06', '2025-12-18 05:33:06');

-- --------------------------------------------------------

--
-- Table structure for table `room_tier_classifications`
--

CREATE TABLE `room_tier_classifications` (
  `room_id` int NOT NULL,
  `city` varchar(100) NOT NULL,
  `amenity_count` int NOT NULL,
  `quality_score` decimal(4,2) NOT NULL,
  `assigned_tier` enum('LOW','MID','HIGH') NOT NULL,
  `classified_at` datetime DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Dumping data for table `room_tier_classifications`
--

INSERT INTO `room_tier_classifications` (`room_id`, `city`, `amenity_count`, `quality_score`, `assigned_tier`, `classified_at`) VALUES
(1, 'San Miguel', 3, 0.53, 'MID', '2025-12-16 23:36:29'),
(2, 'San Miguel', 4, 0.78, 'HIGH', '2025-12-16 23:36:30'),
(4, 'San Miguel', 5, 0.97, 'HIGH', '2025-12-16 23:36:30'),
(5, 'San Miguel', 5, 0.80, 'HIGH', '2025-12-16 23:36:30'),
(6, 'San Miguel', 3, 0.69, 'HIGH', '2025-12-16 23:36:30'),
(7, 'Tandag City', 2, 0.31, 'LOW', '2025-12-16 23:36:30'),
(8, 'Tandag City', 3, 0.47, 'MID', '2025-12-16 23:36:30'),
(9, 'Tandag City', 4, 0.66, 'MID', '2025-12-16 23:36:30'),
(10, 'San Miguel', 4, 0.71, 'HIGH', '2025-12-16 23:36:30'),
(11, 'San Miguel', 5, 0.90, 'HIGH', '2025-12-16 23:36:30'),
(13, 'Tandag City', 5, 0.85, 'HIGH', '2025-12-16 23:36:30'),
(14, 'Tandag City', 5, 0.93, 'HIGH', '2025-12-16 23:36:30'),
(15, 'Tandag City', 4, 0.70, 'HIGH', '2025-12-16 23:36:30'),
(16, 'San Miguel', 1, 0.19, 'LOW', '2025-12-16 23:36:30'),
(17, 'San Miguel', 2, 0.34, 'MID', '2025-12-16 23:36:30'),
(19, 'Tandag City', 5, 0.96, 'HIGH', '2025-12-16 23:36:30'),
(20, 'Tandag City', 5, 0.80, 'HIGH', '2025-12-16 23:36:30'),
(21, 'Tandag City', 5, 0.93, 'HIGH', '2025-12-16 23:36:30'),
(34, 'San Miguel', 2, 0.47, 'MID', '2025-12-16 23:36:30'),
(35, 'San Miguel', 3, 0.43, 'MID', '2025-12-16 23:36:30'),
(36, 'Tandag City', 2, 0.42, 'MID', '2025-12-16 23:36:30'),
(38, 'San Miguel', 2, 0.37, 'MID', '2025-12-16 23:36:30'),
(39, 'Tandag City', 3, 0.40, 'MID', '2025-12-16 23:36:30'),
(41, 'Tandag City', 4, 0.69, 'HIGH', '2025-12-18 05:25:34'),
(42, 'Tandag City', 3, 0.55, 'MID', '2025-12-18 05:23:00'),
(43, 'Tandag City', 5, 0.95, 'HIGH', '2025-12-18 05:23:00'),
(44, 'Tandag City', 3, 0.52, 'MID', '2025-12-18 04:31:56'),
(45, 'San Miguel', 5, 0.90, 'HIGH', '2025-12-18 13:33:06');

-- --------------------------------------------------------

--
-- Table structure for table `search_logs`
--

CREATE TABLE `search_logs` (
  `id` int NOT NULL,
  `user_id` int DEFAULT NULL,
  `city` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `budget` int DEFAULT NULL,
  `wants_wifi` tinyint(1) DEFAULT '0',
  `wants_ac` tinyint(1) DEFAULT '0',
  `wants_bathroom` tinyint(1) DEFAULT '0',
  `wants_kitchen` tinyint(1) DEFAULT '0',
  `wants_parking` tinyint(1) DEFAULT '0',
  `results_count` int DEFAULT '0',
  `searched_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `search_logs`
--

INSERT INTO `search_logs` (`id`, `user_id`, `city`, `budget`, `wants_wifi`, `wants_ac`, `wants_bathroom`, `wants_kitchen`, `wants_parking`, `results_count`, `searched_at`) VALUES
(1, 5, 'San Miguel', 5000, 0, 0, 1, 0, 0, 19, '2025-10-25 06:25:55'),
(2, 5, 'San Miguel', 2500, 0, 0, 0, 0, 0, 19, '2025-10-25 06:41:02'),
(3, 5, 'San Miguel', 5000, 0, 0, 0, 0, 0, 19, '2025-10-25 06:41:22'),
(4, 5, 'San Miguel', 5000, 0, 0, 0, 0, 0, 19, '2025-10-25 06:43:55'),
(5, 5, 'San Miguel', 5000, 0, 0, 0, 0, 0, 19, '2025-10-25 06:45:11'),
(6, 5, 'San Miguel', 5000, 0, 0, 0, 0, 0, 19, '2025-10-25 06:52:05'),
(7, 5, 'San Miguel', 5000, 0, 0, 1, 0, 0, 19, '2025-10-25 07:10:27'),
(8, 7, 'San Miguel', 5000, 1, 0, 1, 0, 0, 19, '2025-11-01 10:20:44'),
(9, 7, 'San Miguel', 3500, 0, 0, 1, 0, 0, 19, '2025-11-01 10:20:55'),
(10, 7, 'San Miguel', 1000, 1, 0, 1, 0, 0, 19, '2025-11-01 10:21:05'),
(11, 7, 'San Miguel', 3000, 1, 0, 1, 0, 0, 19, '2025-11-01 10:21:56'),
(12, 7, 'San Miguel', 3000, 1, 0, 1, 0, 0, 19, '2025-11-01 10:22:17'),
(13, 7, 'San Miguel', 2500, 1, 0, 1, 0, 0, 19, '2025-11-01 10:24:39'),
(14, 7, 'San Miguel', 2500, 1, 0, 1, 0, 0, 19, '2025-11-01 10:24:41'),
(15, NULL, 'Tandag City', 3000, 1, 1, 1, 1, 1, 19, '2025-11-01 11:17:39'),
(16, NULL, 'Tandag City', 14500, 1, 1, 0, 1, 1, 19, '2025-11-01 11:18:30'),
(17, NULL, 'Tandag City', 3500, 1, 1, 0, 0, 0, 19, '2025-11-01 11:18:38'),
(18, NULL, 'Tandag City', 8000, 1, 1, 0, 0, 0, 19, '2025-11-01 11:18:46'),
(19, NULL, 'Tandag City', 2500, 1, 1, 0, 0, 0, 19, '2025-11-01 11:18:54'),
(20, NULL, 'Tandag City', 1500, 1, 1, 0, 0, 0, 19, '2025-11-01 11:19:01'),
(21, NULL, 'Tandag City', 2000, 1, 1, 0, 0, 0, 19, '2025-11-01 11:19:14'),
(22, NULL, 'Tandag City', 3500, 1, 1, 0, 0, 0, 19, '2025-11-01 11:20:38'),
(23, NULL, 'Tandag City', 1000, 1, 1, 0, 0, 0, 19, '2025-11-01 11:20:46'),
(24, NULL, 'Tandag City', 2000, 1, 1, 0, 0, 0, 19, '2025-11-01 11:20:54'),
(25, NULL, 'Tandag City', 2000, 1, 1, 0, 0, 0, 20, '2025-11-01 11:45:30'),
(26, NULL, 'Tandag City', 2500, 1, 1, 0, 0, 0, 20, '2025-11-01 11:45:41'),
(27, NULL, 'Tandag City', 1500, 1, 1, 0, 0, 0, 20, '2025-11-01 11:45:46'),
(28, NULL, 'Tandag City', 5000, 1, 1, 0, 0, 0, 20, '2025-11-01 11:45:51'),
(29, NULL, 'Tandag City', 3000, 1, 1, 0, 0, 0, 20, '2025-11-01 11:45:57'),
(30, NULL, 'Tandag City', 2000, 1, 1, 0, 0, 0, 20, '2025-11-01 11:46:02'),
(31, NULL, 'San Miguel', 3500, 1, 1, 0, 0, 0, 20, '2025-11-05 00:37:24'),
(32, 5, 'San Miguel', 2000, 0, 0, 0, 0, 0, 20, '2025-11-05 05:07:15'),
(33, 5, 'San Miguel', 2000, 0, 0, 0, 0, 0, 20, '2025-11-05 05:11:00'),
(34, 5, 'San Miguel', 2000, 0, 0, 0, 0, 0, 20, '2025-11-05 05:11:50'),
(35, 5, 'San Miguel', 2000, 0, 0, 0, 0, 0, 20, '2025-11-05 05:12:05'),
(36, 5, 'San Miguel', 2000, 0, 0, 0, 0, 0, 20, '2025-11-05 05:15:02'),
(37, 5, 'San Miguel', 2000, 0, 0, 0, 0, 0, 20, '2025-11-05 05:15:12'),
(38, 5, 'San Miguel', 2000, 0, 0, 0, 0, 0, 20, '2025-11-05 05:15:13'),
(39, 5, 'San Miguel', 2000, 0, 0, 0, 0, 0, 20, '2025-11-05 05:15:13'),
(40, 5, 'San Miguel', 2500, 1, 1, 1, 1, 1, 20, '2025-11-05 05:18:33'),
(41, 5, 'San Miguel', 2500, 0, 1, 1, 1, 1, 20, '2025-11-05 05:19:52'),
(42, 5, 'Tandag City', 2500, 0, 1, 1, 1, 1, 20, '2025-11-05 05:20:14'),
(43, 5, 'Tandag City', 2500, 1, 1, 1, 1, 1, 20, '2025-11-05 05:24:37'),
(44, 5, 'Tandag City', 2500, 1, 1, 1, 1, 1, 20, '2025-11-05 05:27:22'),
(45, 5, 'Tandag City', 2500, 1, 1, 1, 1, 1, 20, '2025-11-05 05:29:36'),
(46, 5, 'Tandag City', 2500, 1, 1, 1, 1, 1, 20, '2025-11-05 05:29:58'),
(47, 5, 'Tandag City', 2500, 1, 1, 1, 1, 1, 20, '2025-11-05 05:37:11'),
(48, 5, 'Tandag City', 2500, 1, 1, 1, 1, 1, 20, '2025-11-05 05:38:25'),
(49, 5, 'Tandag City', 2500, 1, 1, 1, 1, 1, 20, '2025-11-05 05:46:55'),
(50, 5, 'Tandag City', 2500, 1, 1, 1, 1, 1, 20, '2025-11-05 06:02:15'),
(51, 5, 'Tandag City', 2500, 1, 1, 1, 1, 1, 20, '2025-11-05 06:07:13'),
(52, 5, 'Tandag City', 2500, 1, 1, 1, 1, 1, 20, '2025-11-05 06:10:09'),
(53, 5, 'Tandag City', 2500, 1, 1, 1, 1, 1, 20, '2025-11-05 06:11:00'),
(54, 5, 'Tandag City', 2500, 1, 1, 1, 1, 1, 20, '2025-11-05 06:20:03'),
(55, 5, 'Tandag City', 5000, 1, 1, 0, 0, 0, 20, '2025-11-05 06:20:23'),
(56, 5, 'Tandag City', 5000, 1, 1, 0, 0, 0, 20, '2025-11-05 06:21:55'),
(57, 5, 'San Miguel', 3000, 1, 1, 0, 0, 0, 20, '2025-11-11 09:42:02'),
(58, 5, 'San Miguel', 3500, 1, 1, 0, 0, 0, 20, '2025-11-11 09:50:22'),
(59, 5, 'San Miguel', 3000, 1, 1, 0, 0, 0, 20, '2025-11-11 09:51:30'),
(60, NULL, 'San Miguel', 4000, 1, 1, 0, 0, 0, 20, '2025-11-12 01:52:59'),
(61, NULL, 'San Miguel', 4000, 1, 1, 0, 0, 0, 20, '2025-11-12 01:53:22'),
(62, NULL, 'Tandag City', 5000, 0, 1, 0, 0, 0, 20, '2025-11-12 02:09:20'),
(63, NULL, 'Tandag City', 5000, 0, 1, 0, 0, 0, 20, '2025-11-12 02:18:48'),
(64, NULL, 'Tandag City', 4000, 0, 1, 1, 0, 0, 20, '2025-11-12 02:19:39'),
(65, 5, 'San Miguel', 3000, 1, 1, 0, 0, 0, 20, '2025-11-12 02:24:32'),
(66, 5, 'San Miguel', 3000, 1, 1, 0, 0, 0, 20, '2025-11-12 02:25:04'),
(67, 5, 'San Miguel', 3000, 1, 1, 0, 0, 0, 20, '2025-11-12 02:34:08'),
(68, 5, 'San Miguel', 5000, 0, 0, 0, 0, 0, 20, '2025-11-12 02:34:45'),
(69, 5, 'San Miguel', 5000, 0, 0, 0, 0, 0, 20, '2025-11-12 02:43:07'),
(70, 5, 'San Miguel', 5000, 0, 0, 0, 0, 0, 20, '2025-11-12 02:46:14'),
(71, 5, 'San Miguel', 1000, 1, 1, 0, 0, 0, 20, '2025-11-12 02:48:18'),
(72, 5, 'San Miguel', 1000, 1, 1, 0, 0, 0, 20, '2025-11-12 02:51:25'),
(73, 5, 'San Miguel', 1000, 1, 1, 0, 0, 0, 20, '2025-11-12 02:51:44'),
(74, 5, 'San Miguel', 1000, 1, 1, 0, 0, 0, 20, '2025-11-12 02:53:53'),
(75, 5, 'San Miguel', 1000, 1, 1, 0, 0, 0, 20, '2025-11-12 02:59:58'),
(76, 5, 'San Miguel', 1000, 1, 1, 0, 0, 0, 20, '2025-11-12 03:01:11'),
(77, 5, 'San Miguel', 4000, 0, 0, 1, 1, 0, 20, '2025-11-12 03:03:17'),
(78, 5, 'San Miguel', 3500, 1, 0, 1, 0, 0, 20, '2025-11-12 03:04:51'),
(79, 5, 'San Miguel', 4000, 1, 1, 0, 0, 0, 20, '2025-11-12 03:05:05'),
(80, 5, 'San Miguel', 4000, 1, 1, 0, 0, 0, 20, '2025-11-12 03:06:07'),
(81, 5, 'Tandag City', 4000, 0, 0, 1, 0, 0, 20, '2025-11-12 03:19:52'),
(82, NULL, 'San Miguel', 3500, 1, 1, 0, 1, 1, 20, '2025-11-12 04:34:34'),
(83, NULL, 'San Miguel', 3500, 0, 1, 0, 0, 0, 20, '2025-11-12 04:57:17'),
(84, NULL, 'San Miguel', 3500, 1, 1, 0, 0, 0, 20, '2025-11-12 05:02:36'),
(85, NULL, 'Tandag City', 2500, 1, 1, 0, 0, 0, 20, '2025-11-13 04:48:49'),
(86, NULL, 'San Miguel', 4000, 0, 0, 1, 1, 0, 20, '2025-11-13 04:50:19'),
(87, 5, 'San Miguel', 5000, 0, 0, 0, 1, 1, 20, '2025-11-13 04:55:26'),
(88, 5, 'Tandag City', 1500, 0, 0, 1, 0, 0, 20, '2025-11-13 04:55:40'),
(89, 5, 'San Miguel', 3000, 1, 1, 0, 0, 0, 20, '2025-11-13 05:52:52'),
(90, 5, 'San Miguel', 5000, 0, 0, 0, 1, 0, 20, '2025-11-13 06:01:05'),
(91, 5, 'Tandag City', 1000, 0, 1, 0, 0, 0, 20, '2025-11-13 06:02:43'),
(92, 5, 'San Miguel', 4000, 1, 1, 1, 0, 0, 20, '2025-11-13 06:06:53'),
(93, 5, 'San Miguel', 4000, 0, 0, 1, 0, 0, 20, '2025-11-13 06:26:08'),
(94, 5, 'San Miguel', 3500, 1, 0, 1, 0, 0, 20, '2025-11-13 06:27:08'),
(95, 5, 'Tandag City', 3000, 1, 0, 1, 1, 0, 20, '2025-11-13 06:27:35'),
(96, 5, 'Tandag City', 3000, 1, 0, 1, 0, 0, 20, '2025-11-13 06:28:18'),
(97, NULL, 'San Miguel', 3500, 1, 1, 1, 1, 1, 20, '2025-11-14 12:14:05'),
(98, NULL, 'San Miguel', 3500, 1, 1, 1, 1, 1, 20, '2025-11-14 12:14:39'),
(99, NULL, 'San Miguel', 5000, 0, 1, 1, 0, 0, 20, '2025-11-16 05:56:00'),
(100, NULL, 'San Miguel', 5000, 0, 1, 1, 0, 0, 20, '2025-11-16 05:56:02'),
(101, NULL, 'San Miguel', 5000, 0, 1, 1, 0, 0, 20, '2025-11-16 05:56:02'),
(102, NULL, 'San Miguel', 5000, 0, 1, 1, 0, 0, 20, '2025-11-19 06:39:03'),
(103, NULL, 'Tandag City', 5000, 0, 0, 0, 0, 0, 20, '2025-11-19 07:01:26'),
(104, 9, 'Tandag City', 5000, 1, 1, 1, 1, 1, 20, '2025-11-26 02:48:43'),
(105, NULL, 'San Miguel', 5000, 0, 1, 1, 0, 0, 20, '2025-11-27 09:29:32'),
(106, NULL, 'Tandag City', 5000, 0, 1, 1, 0, 0, 20, '2025-11-27 13:32:52'),
(107, NULL, 'Tandag City', 5000, 0, 1, 1, 0, 0, 20, '2025-11-27 13:57:06'),
(108, 5, 'San Miguel', 2000, 0, 0, 0, 0, 1, 20, '2025-11-28 09:42:13'),
(109, NULL, 'San Miguel', 4500, 0, 1, 0, 0, 0, 20, '2025-11-28 09:47:06'),
(110, NULL, 'Tandag City', 5000, 0, 1, 1, 0, 0, 20, '2025-11-28 09:47:52'),
(111, NULL, 'San Miguel', 4500, 1, 1, 0, 0, 0, 20, '2025-12-01 15:11:42'),
(112, NULL, 'San Miguel', 3000, 1, 1, 0, 0, 0, 20, '2025-12-01 15:43:08'),
(113, NULL, 'San Miguel', 3000, 1, 1, 0, 0, 0, 20, '2025-12-01 15:46:32'),
(114, NULL, 'San Miguel', 3000, 1, 1, 0, 0, 0, 20, '2025-12-01 15:46:36'),
(115, NULL, 'Tandag City', 3500, 1, 0, 1, 1, 0, 20, '2025-12-04 03:38:15'),
(116, NULL, 'Tandag City', 2500, 0, 0, 1, 1, 0, 20, '2025-12-04 03:56:02'),
(117, NULL, 'Tandag City', 11500, 0, 1, 0, 0, 1, 20, '2025-12-04 03:56:16'),
(118, NULL, 'Tandag City', 2000, 1, 1, 0, 0, 1, 20, '2025-12-04 03:56:28'),
(119, NULL, 'Tandag City', 2500, 1, 1, 1, 0, 0, 20, '2025-12-04 03:56:44'),
(120, NULL, 'Tandag City', 3000, 0, 0, 1, 1, 1, 20, '2025-12-04 03:56:53'),
(121, NULL, 'Tandag City', 9000, 0, 1, 0, 0, 0, 20, '2025-12-04 03:57:00'),
(122, NULL, 'Tandag City', 9500, 0, 0, 0, 1, 0, 20, '2025-12-04 03:57:09'),
(123, NULL, 'Tandag City', 11500, 0, 0, 0, 0, 1, 20, '2025-12-04 03:57:19'),
(124, NULL, 'Tandag City', 3500, 0, 1, 1, 1, 0, 20, '2025-12-04 03:57:45'),
(125, NULL, 'Tandag City', 11000, 0, 1, 0, 0, 1, 20, '2025-12-04 03:57:56'),
(126, NULL, 'Tandag City', 9500, 1, 1, 0, 0, 0, 20, '2025-12-04 03:58:10'),
(127, NULL, 'Tandag City', 10500, 0, 0, 1, 0, 0, 20, '2025-12-04 03:58:18'),
(128, NULL, 'Tandag City', 3000, 0, 0, 0, 1, 1, 20, '2025-12-04 03:58:47'),
(129, NULL, 'Tandag City', 10500, 0, 0, 0, 0, 1, 20, '2025-12-04 03:59:02'),
(130, NULL, 'Tandag City', 8500, 0, 1, 1, 0, 1, 20, '2025-12-04 03:59:13'),
(131, NULL, 'Tandag City', 10000, 0, 0, 1, 0, 1, 20, '2025-12-04 03:59:43'),
(132, NULL, 'Tandag City', 10500, 0, 1, 1, 0, 1, 20, '2025-12-04 03:59:56'),
(133, NULL, 'Tandag City', 9500, 1, 0, 1, 0, 1, 20, '2025-12-04 04:00:19'),
(134, NULL, 'Tandag City', 12500, 0, 1, 0, 0, 1, 20, '2025-12-04 04:00:37'),
(135, NULL, 'Tandag City', 3000, 1, 1, 0, 0, 0, 20, '2025-12-04 04:01:06'),
(136, NULL, 'Tandag City', 15000, 1, 0, 1, 0, 1, 20, '2025-12-04 04:01:24'),
(137, 5, 'Tandag City', 4000, 0, 1, 1, 0, 0, 20, '2025-12-04 04:09:15'),
(138, 5, 'Tandag City', 9500, 0, 0, 1, 1, 0, 20, '2025-12-04 10:33:10'),
(139, 5, 'Tandag City', 11000, 1, 0, 0, 0, 0, 20, '2025-12-04 10:33:25'),
(140, 5, 'Tandag City', 5000, 0, 0, 0, 1, 1, 20, '2025-12-04 10:33:47'),
(141, 5, 'Tandag City', 3000, 1, 0, 0, 1, 0, 20, '2025-12-04 10:33:59'),
(142, 5, 'Tandag City', 2000, 0, 1, 0, 0, 1, 20, '2025-12-04 10:34:09'),
(143, 5, 'Tandag City', 3000, 0, 1, 1, 0, 0, 20, '2025-12-04 10:34:20'),
(144, 5, 'Tandag City', 4000, 0, 1, 0, 1, 0, 20, '2025-12-04 10:34:59'),
(145, 5, 'Tandag City', 5000, 0, 0, 1, 0, 1, 20, '2025-12-04 10:35:13'),
(146, 5, 'Tandag City', 6000, 1, 1, 0, 0, 1, 20, '2025-12-04 10:35:26'),
(147, 5, 'Tandag City', 7000, 0, 1, 1, 1, 0, 20, '2025-12-04 10:35:36'),
(148, 5, 'Tandag City', 4000, 0, 0, 1, 0, 1, 20, '2025-12-04 10:35:50'),
(149, 5, 'Tandag City', 8000, 0, 0, 0, 1, 1, 20, '2025-12-04 10:36:04'),
(150, 5, 'Tandag City', 8500, 1, 0, 0, 0, 0, 20, '2025-12-04 10:36:21'),
(151, 5, 'Tandag City', 8500, 1, 0, 0, 0, 0, 20, '2025-12-04 10:44:04'),
(152, 5, 'Tandag City', 8500, 1, 0, 0, 0, 0, 20, '2025-12-04 10:47:25'),
(153, 5, 'Tandag City', 8500, 1, 0, 0, 0, 0, 20, '2025-12-04 10:47:31'),
(154, 5, 'Tandag City', 8500, 1, 0, 0, 0, 0, 20, '2025-12-04 10:50:10'),
(155, 5, 'Tandag City', 1500, 1, 0, 0, 1, 0, 20, '2025-12-04 10:51:10'),
(156, 5, 'Tandag City', 4500, 0, 1, 0, 1, 0, 20, '2025-12-04 12:36:06'),
(157, NULL, 'Tandag City', 3500, 0, 1, 0, 1, 0, 20, '2025-12-04 15:24:08'),
(158, NULL, 'Tandag City', 7000, 0, 0, 1, 1, 0, 20, '2025-12-04 15:24:26'),
(159, NULL, 'Tandag City', 1500, 1, 0, 0, 1, 0, 20, '2025-12-04 15:24:37'),
(160, NULL, 'Tandag City', 3000, 1, 1, 0, 0, 0, 20, '2025-12-04 15:24:57'),
(161, NULL, 'Tandag City', 7500, 1, 1, 0, 1, 1, 20, '2025-12-04 15:25:11'),
(162, NULL, 'Tandag City', 3500, 1, 0, 0, 1, 0, 20, '2025-12-04 15:25:24'),
(163, NULL, 'Tandag City', 2000, 0, 0, 1, 1, 0, 20, '2025-12-04 15:25:38'),
(164, NULL, 'Tandag City', 6500, 0, 1, 0, 0, 1, 20, '2025-12-04 15:25:58'),
(165, NULL, 'Tandag City', 4000, 1, 0, 1, 0, 1, 20, '2025-12-04 15:26:14'),
(166, NULL, 'Tandag City', 3000, 1, 1, 0, 0, 0, 20, '2025-12-04 15:26:25'),
(167, NULL, 'Tandag City', 3000, 0, 1, 1, 0, 0, 20, '2025-12-05 04:24:45'),
(168, NULL, 'Tandag City', 3500, 0, 1, 1, 0, 0, 20, '2025-12-05 04:25:30'),
(169, NULL, 'San Miguel', 1500, 0, 1, 0, 0, 0, 20, '2025-12-05 04:32:02'),
(170, NULL, 'San Miguel', 4500, 0, 0, 1, 1, 0, 20, '2025-12-05 04:32:59'),
(171, NULL, 'Tandag City', 3500, 0, 0, 0, 1, 1, 20, '2025-12-05 04:33:15'),
(172, NULL, 'Tandag City', 2000, 1, 0, 0, 0, 0, 20, '2025-12-05 04:33:29'),
(173, NULL, 'Tandag City', 5500, 0, 1, 0, 1, 0, 20, '2025-12-05 04:33:39'),
(174, NULL, 'Tandag City', 9500, 0, 1, 1, 1, 1, 20, '2025-12-05 04:34:09'),
(175, NULL, 'Tandag City', 3500, 0, 1, 0, 1, 0, 20, '2025-12-05 04:34:20'),
(176, NULL, 'San Miguel', 2500, 0, 1, 1, 0, 0, 20, '2025-12-05 04:34:32'),
(177, NULL, 'San Miguel', 6500, 0, 1, 1, 0, 0, 20, '2025-12-05 04:35:13'),
(178, NULL, 'San Miguel', 2500, 1, 1, 1, 1, 1, 20, '2025-12-05 04:35:27'),
(179, NULL, 'San Miguel', 4500, 1, 1, 0, 0, 1, 20, '2025-12-05 04:36:47'),
(180, NULL, 'San Miguel', 3000, 0, 0, 0, 1, 1, 20, '2025-12-05 04:37:12'),
(181, NULL, 'San Miguel', 3500, 1, 0, 1, 0, 1, 20, '2025-12-05 04:37:30'),
(182, NULL, 'San Miguel', 3000, 0, 0, 1, 1, 1, 20, '2025-12-05 04:37:44'),
(183, NULL, 'San Miguel', 3500, 0, 0, 1, 1, 1, 20, '2025-12-05 04:38:55'),
(184, NULL, 'San Miguel', 8500, 0, 1, 1, 0, 0, 20, '2025-12-05 04:39:07'),
(185, NULL, 'San Miguel', 6500, 1, 1, 1, 1, 0, 20, '2025-12-05 04:39:27'),
(186, NULL, 'San Miguel', 3500, 1, 0, 0, 1, 0, 20, '2025-12-05 04:40:36'),
(187, NULL, 'San Miguel', 9000, 1, 0, 0, 1, 1, 20, '2025-12-05 04:41:23'),
(188, NULL, 'San Miguel', 9000, 1, 0, 0, 1, 1, 20, '2025-12-05 05:23:41'),
(189, NULL, 'San Miguel', 3500, 0, 0, 0, 1, 1, 20, '2025-12-05 05:23:53'),
(190, NULL, 'San Miguel', 2500, 1, 0, 1, 0, 0, 20, '2025-12-05 05:24:48'),
(191, NULL, 'San Miguel', 3000, 1, 1, 0, 0, 0, 20, '2025-12-05 08:00:01'),
(192, NULL, 'San Miguel', 2500, 0, 0, 1, 1, 0, 20, '2025-12-05 08:01:33'),
(193, NULL, 'San Miguel', 4500, 1, 1, 0, 0, 1, 20, '2025-12-05 08:02:11'),
(194, NULL, 'San Miguel', 15500, 0, 1, 1, 0, 1, 20, '2025-12-05 08:03:01'),
(195, NULL, 'San Miguel', 3500, 1, 0, 0, 0, 0, 20, '2025-12-05 08:03:28'),
(196, NULL, 'San Miguel', 5000, 0, 1, 1, 0, 0, 20, '2025-12-05 08:03:54'),
(197, NULL, 'San Miguel', 3000, 0, 0, 0, 1, 0, 20, '2025-12-05 08:04:21'),
(198, NULL, 'San Miguel', 13000, 0, 1, 0, 0, 0, 20, '2025-12-05 08:04:45'),
(199, NULL, 'San Miguel', 9500, 1, 1, 1, 1, 1, 20, '2025-12-05 08:05:10'),
(200, NULL, 'San Miguel', 5000, 0, 1, 1, 0, 0, 20, '2025-12-05 08:05:34'),
(201, NULL, 'San Miguel', 8500, 0, 1, 1, 0, 0, 20, '2025-12-05 08:05:54'),
(202, NULL, 'San Miguel', 11500, 0, 1, 0, 1, 0, 20, '2025-12-05 08:06:10'),
(203, NULL, 'San Miguel', 2500, 0, 1, 1, 1, 0, 20, '2025-12-05 08:06:29'),
(204, NULL, 'San Miguel', 4000, 0, 0, 1, 1, 1, 20, '2025-12-05 08:06:49'),
(205, NULL, 'San Miguel', 10000, 1, 0, 0, 0, 0, 20, '2025-12-05 08:10:25'),
(206, NULL, 'San Miguel', 4000, 1, 0, 1, 1, 1, 20, '2025-12-05 08:10:47'),
(207, NULL, 'San Miguel', 8500, 0, 1, 0, 0, 0, 20, '2025-12-05 08:10:51'),
(208, NULL, 'San Miguel', 18500, 1, 1, 1, 1, 1, 20, '2025-12-05 08:10:57'),
(209, NULL, 'San Miguel', 8000, 0, 0, 0, 1, 1, 20, '2025-12-05 08:11:19'),
(210, NULL, 'San Miguel', 11000, 0, 0, 1, 1, 1, 20, '2025-12-05 08:11:37'),
(211, NULL, 'San Miguel', 6000, 0, 0, 0, 0, 1, 20, '2025-12-05 08:11:39'),
(212, NULL, 'San Miguel', 3500, 0, 0, 0, 0, 1, 20, '2025-12-05 08:11:57'),
(213, NULL, 'San Miguel', 1500, 0, 0, 1, 0, 0, 20, '2025-12-05 08:12:00'),
(214, NULL, 'San Miguel', 15000, 1, 1, 1, 1, 1, 20, '2025-12-05 08:12:07'),
(215, NULL, 'San Miguel', 2500, 0, 1, 0, 0, 0, 20, '2025-12-05 08:12:17'),
(216, NULL, 'San Miguel', 12000, 1, 1, 0, 0, 1, 20, '2025-12-05 08:13:07'),
(217, NULL, 'San Miguel', 19000, 1, 1, 1, 1, 1, 20, '2025-12-05 08:13:12'),
(218, NULL, 'San Miguel', 5500, 0, 0, 1, 1, 1, 20, '2025-12-05 08:13:32'),
(219, NULL, 'San Miguel', 2000, 0, 0, 0, 0, 1, 20, '2025-12-05 08:13:45'),
(220, NULL, 'San Miguel', 20000, 1, 1, 1, 1, 1, 20, '2025-12-05 08:13:52'),
(221, NULL, 'San Miguel', 11000, 1, 0, 0, 0, 0, 20, '2025-12-05 08:14:11'),
(222, NULL, 'San Miguel', 3500, 1, 0, 0, 0, 0, 20, '2025-12-05 08:14:20'),
(223, NULL, 'San Miguel', 20000, 1, 0, 0, 0, 0, 20, '2025-12-05 08:14:27'),
(224, NULL, 'San Miguel', 20000, 0, 0, 0, 0, 1, 20, '2025-12-05 08:14:48'),
(225, NULL, 'San Miguel', 8500, 0, 0, 1, 1, 1, 20, '2025-12-05 08:14:58'),
(226, NULL, 'San Miguel', 9500, 0, 1, 0, 0, 1, 20, '2025-12-05 08:15:08'),
(227, NULL, 'San Miguel', 5500, 0, 1, 1, 1, 0, 20, '2025-12-05 08:15:08'),
(228, NULL, 'San Miguel', 9000, 1, 1, 0, 0, 0, 20, '2025-12-05 08:15:17'),
(229, NULL, 'San Miguel', 9500, 1, 1, 1, 1, 1, 20, '2025-12-05 08:15:21'),
(230, NULL, 'San Miguel', 4000, 0, 1, 1, 1, 1, 20, '2025-12-05 08:15:28'),
(231, NULL, 'San Miguel', 14000, 0, 0, 0, 1, 1, 20, '2025-12-05 08:15:37'),
(232, NULL, 'San Miguel', 10000, 0, 0, 0, 1, 1, 20, '2025-12-05 08:15:48'),
(233, NULL, 'San Miguel', 10000, 1, 0, 0, 0, 1, 20, '2025-12-05 08:15:53'),
(234, NULL, 'San Miguel', 8500, 0, 1, 1, 1, 1, 20, '2025-12-05 08:15:57'),
(235, NULL, 'San Miguel', 17500, 0, 1, 0, 0, 1, 20, '2025-12-05 08:16:11'),
(236, NULL, 'San Miguel', 2000, 0, 0, 0, 1, 1, 20, '2025-12-05 08:16:29'),
(237, NULL, 'San Miguel', 16000, 0, 1, 1, 1, 0, 20, '2025-12-05 08:16:41'),
(238, NULL, 'San Miguel', 13000, 0, 1, 1, 1, 0, 20, '2025-12-05 08:16:54'),
(239, NULL, 'San Miguel', 10500, 0, 1, 0, 0, 0, 20, '2025-12-05 08:16:58'),
(240, NULL, 'San Miguel', 10500, 1, 0, 0, 0, 0, 20, '2025-12-05 08:17:05'),
(241, NULL, 'San Miguel', 7500, 0, 0, 0, 1, 1, 20, '2025-12-05 08:17:19'),
(242, NULL, 'San Miguel', 16500, 0, 1, 0, 0, 0, 20, '2025-12-05 08:17:24'),
(243, NULL, 'San Miguel', 13000, 0, 1, 1, 1, 0, 20, '2025-12-05 08:17:27'),
(244, NULL, 'San Miguel', 6500, 1, 0, 0, 0, 1, 20, '2025-12-05 08:17:42'),
(245, NULL, 'San Miguel', 17000, 0, 1, 0, 0, 0, 20, '2025-12-05 08:17:43'),
(246, NULL, 'San Miguel', 8000, 0, 1, 1, 1, 0, 20, '2025-12-05 08:18:00'),
(247, NULL, 'San Miguel', 10500, 0, 0, 0, 1, 0, 20, '2025-12-05 08:18:01'),
(248, NULL, 'Tandag City', 1000, 0, 0, 1, 1, 0, 20, '2025-12-05 08:38:35'),
(249, NULL, 'San Miguel', 4500, 1, 0, 1, 0, 0, 20, '2025-12-14 04:33:47'),
(250, 5, 'San Miguel', 3000, 0, 1, 0, 1, 1, 20, '2025-12-15 12:46:41'),
(251, NULL, 'San Miguel', 4000, 0, 0, 1, 1, 0, 20, '2025-12-16 01:01:18'),
(252, NULL, 'Tandag City', 3000, 0, 0, 0, 1, 1, 20, '2025-12-16 01:05:16'),
(253, NULL, 'Tandag City', 3000, 0, 0, 0, 1, 1, 20, '2025-12-16 01:11:29'),
(254, NULL, 'Tandag City', 3000, 0, 0, 1, 1, 0, 20, '2025-12-16 01:11:49'),
(255, NULL, 'Tandag City', 3000, 0, 0, 1, 1, 0, 20, '2025-12-16 01:12:37'),
(256, NULL, 'Tandag City', 3000, 0, 0, 1, 1, 0, 20, '2025-12-16 01:15:18'),
(257, NULL, 'Tandag City', 3000, 0, 0, 1, 1, 0, 20, '2025-12-16 01:18:01'),
(258, NULL, 'Tandag City', 3000, 0, 0, 1, 1, 0, 20, '2025-12-16 01:18:04'),
(259, 5, 'Tandag City', 3000, 0, 1, 1, 1, 0, 20, '2025-12-16 01:24:12'),
(260, 5, 'San Miguel', 3500, 1, 0, 0, 1, 0, 20, '2025-12-16 14:18:32'),
(261, 5, 'San Miguel', 4500, 0, 0, 1, 1, 1, 20, '2025-12-16 14:38:56'),
(262, 5, 'San Miguel', 2500, 1, 0, 1, 0, 0, 20, '2025-12-17 05:23:57'),
(263, 5, 'San Miguel', 5000, 0, 0, 0, 1, 0, 20, '2025-12-17 06:43:34'),
(264, 5, 'Other', 5000, 1, 1, 1, 1, 1, 20, '2025-12-17 07:14:19'),
(265, 5, 'San Miguel', 5000, 1, 1, 1, 1, 1, 20, '2025-12-17 07:14:56'),
(266, 5, 'Tandag City', 3500, 1, 1, 1, 1, 1, 20, '2025-12-17 07:17:59'),
(267, 5, 'Tandag City', 5000, 1, 1, 1, 1, 1, 20, '2025-12-17 07:22:03'),
(268, 5, 'Tandag City', 3000, 1, 1, 1, 0, 0, 20, '2025-12-17 07:24:54'),
(269, 5, 'Tandag City', 2500, 1, 1, 1, 0, 1, 20, '2025-12-17 07:28:26'),
(270, 5, 'Tandag City', 5000, 0, 1, 1, 0, 0, 20, '2025-12-17 07:34:46'),
(271, 5, 'San Miguel', 3000, 0, 1, 1, 0, 0, 20, '2025-12-17 07:46:47'),
(272, 5, 'Tandag City', 6000, 0, 0, 0, 1, 1, 20, '2025-12-17 07:48:11'),
(273, NULL, 'San Miguel', 3500, 1, 0, 0, 1, 0, 20, '2025-12-17 12:50:25'),
(274, 5, 'Tandag City', 5000, 1, 1, 1, 1, 1, 20, '2025-12-17 13:09:45'),
(275, 5, 'Other', 5000, 1, 1, 1, 1, 1, 20, '2025-12-17 13:17:18'),
(276, NULL, 'Tandag City', 5000, 1, 1, 1, 1, 1, 20, '2025-12-17 19:55:04'),
(277, NULL, 'San Miguel', 5000, 0, 1, 0, 0, 0, 20, '2025-12-17 21:17:06'),
(278, NULL, 'San Miguel', 5000, 0, 1, 0, 0, 0, 20, '2025-12-17 21:23:00'),
(279, 12, 'Tandag City', 3000, 1, 0, 1, 0, 1, 20, '2025-12-17 21:25:34'),
(280, NULL, 'San Miguel', 2500, 1, 1, 1, 0, 0, 20, '2025-12-18 05:16:01'),
(281, NULL, 'San Miguel', 4500, 1, 1, 1, 1, 1, 20, '2025-12-18 05:22:13'),
(282, NULL, 'Tandag City', 3500, 1, 0, 1, 1, 1, 20, '2025-12-18 05:23:04'),
(283, NULL, 'San Miguel', 5000, 1, 1, 1, 1, 0, 20, '2025-12-18 05:23:37'),
(284, NULL, 'San Miguel', 2700, 1, 1, 1, 1, 1, 20, '2025-12-18 10:06:10'),
(285, NULL, 'San Miguel', 3500, 1, 0, 1, 0, 0, 20, '2025-12-19 09:25:00'),
(286, NULL, 'San Miguel', 2500, 1, 0, 1, 0, 0, 20, '2025-12-30 03:09:25'),
(287, NULL, 'San Miguel', 3000, 1, 1, 1, 0, 0, 20, '2026-02-13 12:05:55'),
(288, NULL, 'Other', 8500, 0, 1, 0, 1, 0, 27, '2026-02-21 06:35:08');

-- --------------------------------------------------------

--
-- Table structure for table `training_data`
--

CREATE TABLE `training_data` (
  `id` int NOT NULL,
  `budget` int NOT NULL,
  `wifi` tinyint NOT NULL DEFAULT '0',
  `ac` tinyint NOT NULL DEFAULT '0',
  `bathroom` tinyint NOT NULL DEFAULT '0',
  `kitchen` tinyint NOT NULL DEFAULT '0',
  `parking` tinyint NOT NULL DEFAULT '0',
  `final_price` int NOT NULL,
  `city` varchar(100) NOT NULL,
  `logged_at` datetime DEFAULT CURRENT_TIMESTAMP,
  `room_id` int DEFAULT NULL,
  `tier` enum('LOW','MID','HIGH') DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Dumping data for table `training_data`
--

INSERT INTO `training_data` (`id`, `budget`, `wifi`, `ac`, `bathroom`, `kitchen`, `parking`, `final_price`, `city`, `logged_at`, `room_id`, `tier`) VALUES
(861, 1500, 0, 0, 1, 0, 0, 1500, 'San Miguel', '2025-12-14 12:51:44', 16, 'MID'),
(862, 1600, 0, 0, 1, 0, 0, 1600, 'San Miguel', '2025-12-14 12:51:44', NULL, 'MID'),
(863, 1700, 0, 1, 1, 0, 0, 1700, 'San Miguel', '2025-12-14 12:51:44', NULL, 'MID'),
(864, 1800, 1, 0, 1, 0, 0, 1800, 'San Miguel', '2025-12-14 12:51:44', 17, 'MID'),
(865, 1900, 1, 1, 1, 0, 0, 1900, 'San Miguel', '2025-12-14 12:51:44', NULL, 'MID'),
(866, 2000, 1, 1, 1, 0, 0, 2000, 'San Miguel', '2025-12-14 12:51:44', 7, 'LOW'),
(867, 2100, 1, 1, 1, 1, 0, 2100, 'San Miguel', '2025-12-14 12:51:44', NULL, 'MID'),
(868, 2200, 1, 1, 1, 1, 0, 2200, 'San Miguel', '2025-12-14 12:51:44', 8, 'MID'),
(869, 2300, 1, 1, 1, 1, 1, 2300, 'San Miguel', '2025-12-14 12:51:44', NULL, 'MID'),
(870, 2400, 1, 1, 1, 1, 1, 2400, 'San Miguel', '2025-12-14 12:51:44', NULL, 'MID'),
(871, 2500, 1, 1, 1, 1, 1, 2500, 'San Miguel', '2025-12-14 12:51:44', 1, 'MID'),
(872, 2600, 1, 1, 1, 1, 1, 2600, 'San Miguel', '2025-12-14 12:51:44', 12, 'MID'),
(873, 2700, 1, 1, 1, 1, 1, 2700, 'San Miguel', '2025-12-14 12:51:44', NULL, 'MID'),
(874, 2800, 1, 1, 1, 1, 1, 2800, 'San Miguel', '2025-12-14 12:51:44', 3, 'MID'),
(875, 2900, 1, 1, 1, 1, 1, 2900, 'San Miguel', '2025-12-14 12:51:44', NULL, 'MID'),
(876, 3000, 1, 1, 1, 1, 1, 3000, 'San Miguel', '2025-12-14 12:51:44', 2, 'MID'),
(877, 3100, 1, 1, 1, 1, 1, 3100, 'San Miguel', '2025-12-14 12:51:44', NULL, 'MID'),
(878, 3200, 1, 1, 1, 1, 1, 3200, 'San Miguel', '2025-12-14 12:51:44', 6, 'MID'),
(879, 3300, 1, 1, 1, 1, 1, 3300, 'San Miguel', '2025-12-14 12:51:44', NULL, 'MID'),
(880, 3400, 1, 1, 1, 1, 1, 3400, 'San Miguel', '2025-12-14 12:51:44', NULL, 'MID'),
(881, 3500, 1, 1, 1, 1, 1, 3500, 'San Miguel', '2025-12-14 12:51:44', 4, 'MID'),
(882, 3600, 1, 1, 1, 1, 1, 3600, 'San Miguel', '2025-12-14 12:51:44', NULL, 'MID'),
(883, 3700, 1, 1, 1, 1, 1, 3700, 'San Miguel', '2025-12-14 12:51:44', NULL, 'MID'),
(884, 3800, 1, 1, 1, 1, 1, 3800, 'San Miguel', '2025-12-14 12:51:44', NULL, 'MID'),
(885, 3900, 1, 1, 1, 1, 1, 3900, 'San Miguel', '2025-12-14 12:51:44', NULL, 'MID'),
(886, 4000, 1, 1, 1, 1, 1, 4000, 'San Miguel', '2025-12-14 12:51:44', 5, 'MID'),
(887, 4100, 1, 1, 1, 1, 1, 4100, 'San Miguel', '2025-12-14 12:51:44', NULL, 'MID'),
(888, 4200, 1, 1, 1, 1, 1, 4200, 'San Miguel', '2025-12-14 12:51:44', 15, 'HIGH'),
(889, 4300, 1, 1, 1, 1, 1, 4300, 'San Miguel', '2025-12-14 12:51:44', NULL, 'MID'),
(890, 4400, 1, 1, 1, 1, 1, 4400, 'San Miguel', '2025-12-14 12:51:44', NULL, 'MID'),
(891, 4500, 1, 1, 1, 1, 1, 4500, 'San Miguel', '2025-12-14 12:51:44', 13, 'HIGH'),
(892, 4600, 1, 1, 1, 1, 1, 4600, 'San Miguel', '2025-12-14 12:51:44', NULL, 'MID'),
(893, 4700, 1, 1, 1, 1, 1, 4700, 'San Miguel', '2025-12-14 12:51:44', NULL, 'MID'),
(894, 4800, 1, 1, 1, 1, 1, 4800, 'San Miguel', '2025-12-14 12:51:44', NULL, 'MID'),
(895, 4900, 1, 1, 1, 1, 1, 4900, 'San Miguel', '2025-12-14 12:51:44', NULL, 'MID'),
(896, 5000, 1, 1, 1, 1, 1, 5000, 'San Miguel', '2025-12-14 12:51:44', 14, 'HIGH'),
(897, 1200, 0, 0, 1, 0, 0, 1200, 'Tandag City', '2025-12-14 12:51:44', NULL, 'MID'),
(898, 1300, 0, 0, 1, 0, 0, 1300, 'Tandag City', '2025-12-14 12:51:44', 40, 'MID'),
(899, 1400, 0, 1, 1, 0, 0, 1400, 'Tandag City', '2025-12-14 12:51:44', NULL, 'MID'),
(900, 1500, 1, 0, 1, 0, 0, 1500, 'Tandag City', '2025-12-14 12:51:44', 16, 'MID'),
(901, 1600, 1, 1, 1, 0, 0, 1600, 'Tandag City', '2025-12-14 12:51:44', NULL, 'MID'),
(902, 1700, 1, 1, 1, 0, 0, 1700, 'Tandag City', '2025-12-14 12:51:44', NULL, 'MID'),
(903, 1800, 1, 1, 1, 1, 0, 1800, 'Tandag City', '2025-12-14 12:51:44', 17, 'MID'),
(904, 1900, 1, 1, 1, 1, 0, 1900, 'Tandag City', '2025-12-14 12:51:44', NULL, 'MID'),
(905, 2000, 1, 1, 1, 1, 1, 2000, 'Tandag City', '2025-12-14 12:51:44', 7, 'LOW'),
(906, 2100, 1, 1, 1, 1, 1, 2100, 'Tandag City', '2025-12-14 12:51:44', NULL, 'MID'),
(907, 2200, 1, 1, 1, 1, 1, 2200, 'Tandag City', '2025-12-14 12:51:44', 8, 'MID'),
(908, 2300, 1, 1, 1, 1, 1, 2300, 'Tandag City', '2025-12-14 12:51:44', NULL, 'MID'),
(909, 2400, 1, 1, 1, 1, 1, 2400, 'Tandag City', '2025-12-14 12:51:44', NULL, 'MID'),
(910, 2500, 1, 1, 1, 1, 1, 2500, 'Tandag City', '2025-12-14 12:51:44', 1, 'MID'),
(911, 2600, 1, 1, 1, 1, 1, 2600, 'Tandag City', '2025-12-14 12:51:44', 12, 'MID'),
(912, 2700, 1, 1, 1, 1, 1, 2700, 'Tandag City', '2025-12-14 12:51:44', NULL, 'MID'),
(913, 2800, 1, 1, 1, 1, 1, 2800, 'Tandag City', '2025-12-14 12:51:44', 3, 'MID'),
(914, 2900, 1, 1, 1, 1, 1, 2900, 'Tandag City', '2025-12-14 12:51:44', NULL, 'MID'),
(915, 3000, 1, 1, 1, 1, 1, 3000, 'Tandag City', '2025-12-14 12:51:44', 2, 'MID'),
(916, 3100, 1, 1, 1, 1, 1, 3100, 'Tandag City', '2025-12-14 12:51:44', NULL, 'MID'),
(917, 3200, 1, 1, 1, 1, 1, 3200, 'Tandag City', '2025-12-14 12:51:44', 6, 'MID'),
(918, 3300, 1, 1, 1, 1, 1, 3300, 'Tandag City', '2025-12-14 12:51:44', NULL, 'MID'),
(919, 3400, 1, 1, 1, 1, 1, 3400, 'Tandag City', '2025-12-14 12:51:44', NULL, 'MID'),
(920, 3500, 1, 1, 1, 1, 1, 3500, 'Tandag City', '2025-12-14 12:51:44', 4, 'MID'),
(921, 3600, 1, 1, 1, 1, 1, 3600, 'Tandag City', '2025-12-14 12:51:44', NULL, 'MID'),
(922, 3700, 1, 1, 1, 1, 1, 3700, 'Tandag City', '2025-12-14 12:51:44', NULL, 'MID'),
(923, 3800, 1, 1, 1, 1, 1, 3800, 'Tandag City', '2025-12-14 12:51:44', NULL, 'MID'),
(924, 3900, 1, 1, 1, 1, 1, 3900, 'Tandag City', '2025-12-14 12:51:44', NULL, 'MID'),
(925, 4000, 1, 1, 1, 1, 1, 4000, 'Tandag City', '2025-12-14 12:51:44', 5, 'MID'),
(934, 6000, 0, 0, 0, 1, 1, 4500, 'Tandag City', '2025-12-17 15:59:07', 13, 'HIGH'),
(935, 3000, 1, 0, 1, 0, 1, 3000, 'Tandag City', '2025-12-18 05:26:24', 42, 'MID'),
(936, 2500, 1, 1, 1, 0, 0, 3500, 'San Miguel', '2025-12-18 13:19:14', 4, 'HIGH'),
(937, 2500, 1, 1, 1, 0, 0, 2800, 'San Miguel', '2025-12-18 13:19:16', 10, 'HIGH'),
(938, 3500, 1, 0, 1, 1, 1, 2200, 'Tandag City', '2025-12-18 13:23:14', 8, 'MID');

-- --------------------------------------------------------

--
-- Table structure for table `users`
--

CREATE TABLE `users` (
  `id` int NOT NULL,
  `email` varchar(100) NOT NULL,
  `password` varchar(255) NOT NULL,
  `role` enum('admin','owner') NOT NULL DEFAULT 'owner',
  `full_name` varchar(100) NOT NULL,
  `phone` varchar(20) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Dumping data for table `users`
--

INSERT INTO `users` (`id`, `email`, `password`, `role`, `full_name`, `phone`, `created_at`) VALUES
(2, 'juan.delacruz@email.com', '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', 'owner', 'Juan Dela Cruz', '09171234567', '2025-10-08 03:15:39'),
(3, 'maria.santos@email.com', '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', 'owner', 'Maria Santos', '09189876543', '2025-10-08 03:15:39'),
(4, 'pedro.reyes@email.com', '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', 'owner', 'Pedro Reyes', '09191122334', '2025-10-08 03:15:39'),
(5, 'hisokajudaywon@gmail.com', '$2y$10$phqLWu61U/yWTEDe1PcNju1/1Up5xh3CSFSpAJvX/XxyB.3m0vVTW', 'owner', 'Mistiso A. Judyawon', '09123456789', '2025-10-08 07:33:06'),
(6, 'myadmin@test.com', '$2y$10$QU.Ca3dFTN82HgTEJFqkt.n6qRBDVQvDaS88SVWdedNqE.VIBVL9q', 'admin', 'Admin Test', '09123456789', '2025-10-08 07:44:44'),
(7, 'mistisojudyawon00@gmail.com', '$2y$10$IvjecEGPyGcUY54F4ctNE.0cAMarzL5DUfiepNUqtOnpVjGfppL.W', 'admin', 'Mistiso A. Judyawon', '012321321', '2025-10-16 02:32:42'),
(8, 'mistiso927@gmail.com', '$2y$10$OyfiBcOmv8RmaCImbgcptO4JQuvI.S689F2JF0uOl8s7NWM8iavdq', 'owner', 'Gwapo', '09123456789', '2025-10-21 09:32:07'),
(9, 'judyawongaming@gmail.com', '$2y$10$pO.UWqtQMXmBQEXaa2DQZ.JATLVX6eOproUC.lT6eKB8r4rBw1Sja', 'owner', 'History Houndred', '09213491044', '2025-11-12 04:33:27'),
(10, 'hisoka@gmail.com', '$2y$10$i727gzr01Q5A7s.QoyhvjeWFzPGSfU9./86aezVyAQubtr9hrDDbK', 'owner', 'Mistiso Judyawon', '09213491044', '2025-11-14 12:12:50'),
(11, 'absantillan@nemsu.edu.ph', '$2y$10$2KFDL7NUtV47SsHO8ze2le22O2njsWM3YPOH0K9M3Ejbpn0sbnj1m', 'owner', 'Aldrin Santillan', '9304166014', '2025-11-28 09:52:52'),
(12, 'MistisoJudyawon123@gmail.com', '$2y$10$sDOTyOSlzPNkcqWxlAOFj.M6I2nbp8HghfRlrkT3rqd6gEB2Ctlxe', 'owner', 'Mistiso Judyawon', '09123456789', '2025-12-17 19:56:05'),
(13, 'mistisomjx123@gmail.com', '$2y$10$f4UQ18Jm6OZFMCcLi61QxeVa4K2XSe/L6Fp1UjjgygbJJziTd.n8y', 'owner', 'james yap', '09213491044', '2025-12-30 02:54:17');

--
-- Indexes for dumped tables
--

--
-- Indexes for table `boarding_houses`
--
ALTER TABLE `boarding_houses`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_owner` (`owner_id`),
  ADD KEY `idx_city` (`city`);

--
-- Indexes for table `model_training_log`
--
ALTER TABLE `model_training_log`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_city` (`city`),
  ADD KEY `idx_training_city` (`city`),
  ADD KEY `idx_training_city_tier` (`city`,`tier`);

--
-- Indexes for table `model_weights`
--
ALTER TABLE `model_weights`
  ADD PRIMARY KEY (`city`);

--
-- Indexes for table `model_weights_tiered`
--
ALTER TABLE `model_weights_tiered`
  ADD PRIMARY KEY (`city`,`tier`),
  ADD KEY `idx_weights_city` (`city`);

--
-- Indexes for table `rooms`
--
ALTER TABLE `rooms`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_bh` (`bh_id`),
  ADD KEY `idx_status` (`status`),
  ADD KEY `idx_price` (`price`);

--
-- Indexes for table `room_tier_classifications`
--
ALTER TABLE `room_tier_classifications`
  ADD PRIMARY KEY (`room_id`),
  ADD KEY `idx_city_tier` (`city`,`assigned_tier`);

--
-- Indexes for table `search_logs`
--
ALTER TABLE `search_logs`
  ADD PRIMARY KEY (`id`),
  ADD KEY `user_id` (`user_id`),
  ADD KEY `idx_city` (`city`),
  ADD KEY `idx_budget` (`budget`),
  ADD KEY `idx_searched_at` (`searched_at`);

--
-- Indexes for table `training_data`
--
ALTER TABLE `training_data`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_city` (`city`),
  ADD KEY `idx_logged_at` (`logged_at`),
  ADD KEY `idx_city_tier` (`city`),
  ADD KEY `idx_training_city_room` (`city`,`room_id`);

--
-- Indexes for table `users`
--
ALTER TABLE `users`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `email` (`email`),
  ADD KEY `idx_email` (`email`),
  ADD KEY `idx_role` (`role`);

--
-- AUTO_INCREMENT for dumped tables
--

--
-- AUTO_INCREMENT for table `boarding_houses`
--
ALTER TABLE `boarding_houses`
  MODIFY `id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=29;

--
-- AUTO_INCREMENT for table `model_training_log`
--
ALTER TABLE `model_training_log`
  MODIFY `id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=61;

--
-- AUTO_INCREMENT for table `rooms`
--
ALTER TABLE `rooms`
  MODIFY `id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=46;

--
-- AUTO_INCREMENT for table `search_logs`
--
ALTER TABLE `search_logs`
  MODIFY `id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=289;

--
-- AUTO_INCREMENT for table `training_data`
--
ALTER TABLE `training_data`
  MODIFY `id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=939;

--
-- AUTO_INCREMENT for table `users`
--
ALTER TABLE `users`
  MODIFY `id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=14;

--
-- Constraints for dumped tables
--

--
-- Constraints for table `boarding_houses`
--
ALTER TABLE `boarding_houses`
  ADD CONSTRAINT `boarding_houses_ibfk_1` FOREIGN KEY (`owner_id`) REFERENCES `users` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `rooms`
--
ALTER TABLE `rooms`
  ADD CONSTRAINT `rooms_ibfk_1` FOREIGN KEY (`bh_id`) REFERENCES `boarding_houses` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `room_tier_classifications`
--
ALTER TABLE `room_tier_classifications`
  ADD CONSTRAINT `fk_room_tier_room` FOREIGN KEY (`room_id`) REFERENCES `rooms` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `search_logs`
--
ALTER TABLE `search_logs`
  ADD CONSTRAINT `search_logs_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL;
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
