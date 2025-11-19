-- =============================================
-- Database Schema for WS Framework
-- =============================================

-- Enable UTF-8 support
SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

-- =============================================
-- Table: users
-- Stores basic user information
-- =============================================
CREATE TABLE IF NOT EXISTS `users` (
    `id` INT(11) NOT NULL AUTO_INCREMENT,
    `identifier` VARCHAR(60) NOT NULL COMMENT 'Unique player identifier (e.g., license, steam, etc.)',
    `name` VARCHAR(100) NOT NULL COMMENT 'Player''s display name',
    `group` VARCHAR(50) DEFAULT 'user' COMMENT 'Permission group',
    `first_seen` TIMESTAMP DEFAULT CURRENT_TIMESTAMP COMMENT 'First time the player connected',
    `last_seen` TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT 'Last time the player was online',
    `banned` TINYINT(1) DEFAULT 0 COMMENT 'Whether the player is banned',
    `ban_reason` TEXT DEFAULT NULL COMMENT 'Reason for ban if applicable',
    `ip` VARCHAR(45) DEFAULT NULL COMMENT 'Last known IP address',
    `discord` VARCHAR(50) DEFAULT NULL COMMENT 'Discord ID if linked',
    `steam` VARCHAR(50) DEFAULT NULL COMMENT 'Steam ID if available',
    `license` VARCHAR(50) DEFAULT NULL COMMENT 'FiveM license identifier',
    PRIMARY KEY (`id`),
    UNIQUE KEY `identifier` (`identifier`),
    KEY `group` (`group`),
    KEY `banned` (`banned`),
    KEY `steam` (`steam`),
    KEY `license` (`license`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =============================================
-- Table: user_characters
-- Stores character data for the character creator
-- =============================================
CREATE TABLE IF NOT EXISTS `user_characters` (
    `id` INT(11) NOT NULL AUTO_INCREMENT,
    `user_id` INT(11) NOT NULL COMMENT 'Reference to users table',
    `identifier` VARCHAR(60) NOT NULL COMMENT 'Same as users.identifier for quick lookups',
    `character_data` LONGTEXT NOT NULL COMMENT 'JSON string with all character customization',
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP COMMENT 'When the character was created',
    `last_updated` TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT 'When the character was last updated',
    `is_active` TINYINT(1) DEFAULT 1 COMMENT 'Whether this is the active character',
    `deleted` TINYINT(1) DEFAULT 0 COMMENT 'Soft delete flag',
    PRIMARY KEY (`id`),
    KEY `user_id` (`user_id`),
    KEY `identifier` (`identifier`),
    KEY `is_active` (`is_active`),
    CONSTRAINT `fk_character_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =============================================
-- Table: user_inventory
-- Player inventory system
-- =============================================
CREATE TABLE IF NOT EXISTS `user_inventory` (
    `id` INT(11) NOT NULL AUTO_INCREMENT,
    `user_id` INT(11) NOT NULL,
    `item` VARCHAR(100) NOT NULL,
    `count` INT(11) NOT NULL DEFAULT 1,
    `metadata` LONGTEXT DEFAULT NULL COMMENT 'JSON string with item metadata',
    `last_updated` TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    KEY `user_id` (`user_id`),
    KEY `item` (`item`),
    CONSTRAINT `fk_inventory_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =============================================
-- Table: user_vehicles
-- Player owned vehicles
-- =============================================
CREATE TABLE IF NOT EXISTS `user_vehicles` (
    `id` INT(11) NOT NULL AUTO_INCREMENT,
    `user_id` INT(11) NOT NULL,
    `vehicle` VARCHAR(100) NOT NULL,
    `plate` VARCHAR(12) NOT NULL,
    `garage` VARCHAR(50) DEFAULT 'impound' COMMENT 'Current garage location',
    `stored` TINYINT(1) DEFAULT 0 COMMENT 'Whether the vehicle is in a garage',
    `mods` LONGTEXT DEFAULT NULL COMMENT 'Vehicle modifications',
    `fuel_level` FLOAT DEFAULT 100.0,
    `engine_health` FLOAT DEFAULT 1000.0,
    `body_health` FLOAT DEFAULT 1000.0,
    `last_updated` TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    UNIQUE KEY `plate` (`plate`),
    KEY `user_id` (`user_id`),
    KEY `garage` (`garage`),
    KEY `stored` (`stored`),
    CONSTRAINT `fk_vehicle_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =============================================
-- Table: user_accounts
-- Player money accounts (bank, money, etc.)
-- =============================================
CREATE TABLE IF NOT EXISTS `user_accounts` (
    `id` INT(11) NOT NULL AUTO_INCREMENT,
    `user_id` INT(11) NOT NULL,
    `name` VARCHAR(50) NOT NULL COMMENT 'Account type (e.g., bank, money, black_money)',
    `amount` DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    `last_updated` TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    UNIQUE KEY `user_account` (`user_id`, `name`),
    CONSTRAINT `fk_account_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =============================================
-- Table: user_identifiers
-- Additional player identifiers
-- =============================================
CREATE TABLE IF NOT EXISTS `user_identifiers` (
    `id` INT(11) NOT NULL AUTO_INCREMENT,
    `user_id` INT(11) NOT NULL,
    `type` VARCHAR(50) NOT NULL COMMENT 'Identifier type (e.g., license, steam, discord)',
    `value` VARCHAR(100) NOT NULL COMMENT 'The actual identifier value',
    `last_updated` TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    UNIQUE KEY `type_value` (`type`, `value`),
    KEY `user_id` (`user_id`),
    KEY `type` (`type`),
    CONSTRAINT `fk_identifier_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =============================================
-- Table: server_logs
-- General server logs
-- =============================================
CREATE TABLE IF NOT EXISTS `server_logs` (
    `id` INT(11) NOT NULL AUTO_INCREMENT,
    `user_id` INT(11) DEFAULT NULL,
    `identifier` VARCHAR(60) DEFAULT NULL,
    `action` VARCHAR(100) NOT NULL,
    `details` TEXT DEFAULT NULL,
    `ip_address` VARCHAR(45) DEFAULT NULL,
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    KEY `user_id` (`user_id`),
    KEY `action` (`action`),
    KEY `created_at` (`created_at`),
    CONSTRAINT `fk_log_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =============================================
-- Initial setup: Create default admin user
-- =============================================
-- This is just an example. In production, you should set up proper authentication
-- INSERT IGNORE INTO `users` (`identifier`, `name`, `group`) 
-- VALUES ('steam:110000112345678', 'Admin', 'admin');

-- =============================================
-- Enable foreign key checks
-- =============================================
SET FOREIGN_KEY_CHECKS = 1;
