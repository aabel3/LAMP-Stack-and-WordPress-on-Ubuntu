-- database-setup.sql
-- Creates the WordPress database and a dedicated, least-privilege user.
--
-- Run as the MariaDB root user:
--   mysql -u root -p < database-setup.sql
--
-- Replace CHANGE_ME_STRONG_PASSWORD before running. Use the same value in
-- /etc/wordpress/config-<hostname>.php.

CREATE DATABASE IF NOT EXISTS myblog;
CREATE USER IF NOT EXISTS 'wpuser'@'localhost' IDENTIFIED BY 'CHANGE_ME_STRONG_PASSWORD';
GRANT ALL PRIVILEGES ON myblog.* TO 'wpuser'@'localhost';
FLUSH PRIVILEGES;
