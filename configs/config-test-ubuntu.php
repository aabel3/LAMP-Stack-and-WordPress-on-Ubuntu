<?php
/*
 * /etc/wordpress/config-test-ubuntu.php
 *
 * The Ubuntu WordPress package loads /etc/wordpress/config-<host>.php, where
 * <host> is the host name used in the browser's URL. Rename this file to match
 * your server's host name (for example config-myserver.php).
 *
 * Replace CHANGE_ME_STRONG_PASSWORD with the password you set in database-setup.sql.
 */
define('DB_NAME', 'myblog');
define('DB_USER', 'wpuser');
define('DB_PASSWORD', 'CHANGE_ME_STRONG_PASSWORD');
define('DB_HOST', 'localhost');
define('WP_CONTENT_DIR', '/usr/share/wordpress/wp-content');
?>
