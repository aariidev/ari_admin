-- phpMyAdmin SQL Dump
-- version 4.8.5
-- https://www.phpmyadmin.net/
--
-- Host: 127.0.0.1
-- Generation Time: Mar 30, 2021 at 06:06 AM
-- Server version: 10.1.38-MariaDB
-- PHP Version: 7.3.3

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
SET AUTOCOMMIT = 0;
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Database: `esx1.2premium`
--

-- --------------------------------------------------------

--
-- Table structure for table `bans`
--

CREATE TABLE `bans` (
  `license` varchar(255) NOT NULL,
  `name` varchar(255) NOT NULL,
  `ip` varchar(255) DEFAULT NULL,
  `discord` varchar(255) DEFAULT NULL,
  `hwid` varchar(255) DEFAULT NULL,
  `steam` varchar(255) DEFAULT NULL,
  `time` int(20) NOT NULL DEFAULT 0,
  `reason` varchar(255) NOT NULL
) ENGINE=MyISAM DEFAULT CHARSET=utf8mb4;

CREATE TABLE `admin_warns` (
  `id` INT AUTO_INCREMENT PRIMARY KEY,
  `license` VARCHAR(255) NOT NULL,
  `player_name` VARCHAR(255) DEFAULT NULL,
  `admin_name` VARCHAR(255) NOT NULL,
  `reason` TEXT NOT NULL,
  `warn_count` INT DEFAULT 1,
  `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX `idx_license` (`license`)
) ENGINE=MyISAM DEFAULT CHARSET=utf8mb4;

--
-- Indexes for dumped tables
--

--
-- Indexes for table `bans`
--
ALTER TABLE `bans`
  ADD PRIMARY KEY (`license`);
COMMIT;

-- --------------------------------------------------------

--
-- Table structure for table `ari_reports`
--

CREATE TABLE IF NOT EXISTS `ari_reports` (
  `id` INT AUTO_INCREMENT PRIMARY KEY,
  `player` VARCHAR(255) NOT NULL,
  `name` VARCHAR(255) DEFAULT NULL,
  `type` VARCHAR(50) DEFAULT NULL,
  `message` TEXT,
  `photo` TEXT,
  `status` VARCHAR(50) DEFAULT 'Pendiente',
  `assigned` VARCHAR(255) DEFAULT NULL,
  `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- --------------------------------------------------------

--
-- Table structure for table `ari_ip_bans`
--

CREATE TABLE IF NOT EXISTS `ari_ip_bans` (
  `id` INT AUTO_INCREMENT PRIMARY KEY,
  `ip` VARCHAR(255) NOT NULL,
  `license` VARCHAR(255) DEFAULT NULL,
  `admin` VARCHAR(255) DEFAULT NULL,
  `reason` TEXT,
  `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX `idx_ip` (`ip`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- v4.0.0: audit log y notas de staff
CREATE TABLE IF NOT EXISTS `admin_audit_log` (
  `id` INT AUTO_INCREMENT PRIMARY KEY,
  `admin_name` VARCHAR(128) NOT NULL,
  `admin_license` VARCHAR(128) DEFAULT NULL,
  `action` VARCHAR(64) NOT NULL,
  `target` VARCHAR(128) DEFAULT NULL,
  `details` TEXT,
  `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX `idx_created` (`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `admin_notes` (
  `id` INT AUTO_INCREMENT PRIMARY KEY,
  `license` VARCHAR(128) NOT NULL,
  `player_name` VARCHAR(128) DEFAULT NULL,
  `admin_name` VARCHAR(128) NOT NULL,
  `note` TEXT NOT NULL,
  `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX `idx_license` (`license`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Índices recomendados en bans (también se crean en runtime vía bootstrap)
-- ALTER TABLE bans ADD INDEX idx_bans_ip (ip);
-- ALTER TABLE bans ADD INDEX idx_bans_discord (discord);
-- ALTER TABLE bans ADD INDEX idx_bans_hwid (hwid);
-- ALTER TABLE bans ADD INDEX idx_bans_steam (steam);

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
