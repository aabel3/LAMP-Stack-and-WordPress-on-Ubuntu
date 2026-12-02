# Setup Guide

Full step-by-step build of the LAMP server and WordPress blog. The examples use the hostname `test-ubuntu` and the address `192.168.245.5`; replace them with your own where they differ. Commands run on the Ubuntu VM unless a step says otherwise. Screenshots of the finished build are in [`../screenshots/`](../screenshots/).

| Step | Topic |
|---|---|
| 1 | [Create the Ubuntu VM](#step-1-create-the-ubuntu-vm) |
| 2 | [Boot to CLI mode](#step-2-boot-to-cli-mode) |
| 3 | [Configure a static IP](#step-3-configure-a-static-ip) |
| 4 | [Configure hostname resolution](#step-4-configure-hostname-resolution) |
| 5 | [Update the system and install packages](#step-5-update-the-system-and-install-packages) |
| 6 | [Switch from UFW to nftables](#step-6-switch-from-ufw-to-nftables) |
| 7 | [Configure the firewall rules](#step-7-configure-the-firewall-rules) |
| 8 | [Check Apache](#step-8-check-apache) |
| 9 | [Test Apache](#step-9-test-apache) |
| 10 | [Check MariaDB](#step-10-check-mariadb) |
| 11 | [Secure MariaDB](#step-11-secure-mariadb) |
| 12 | [Create the WordPress database and user](#step-12-create-the-wordpress-database-and-user) |
| 13 | [Create the Apache virtual host](#step-13-create-the-apache-virtual-host) |
| 14 | [Configure the WordPress database connection](#step-14-configure-the-wordpress-database-connection) |
| 15 | [Complete the WordPress installation](#step-15-complete-the-wordpress-installation) |
| 16 | [Publish a post and verify](#step-16-publish-a-post-and-verify) |

---

## Step 1: Create the Ubuntu VM

Create a new VM from the Ubuntu 24.04 LTS install media.

| Setting | Value |
|---|---|
| VM name | `test-ubuntu` |
| Hostname | Same as the VM name |
| Installation | Full (not minimal) |

---

## Step 2: Boot to CLI Mode

Set the default target to the command line, then switch to it.

```
sudo systemctl set-default multi-user.target
sudo reboot
```

To switch without rebooting:

```
sudo systemctl isolate multi-user.target
```

Verify:

```
$ systemctl get-default
multi-user.target
```

Screenshot: [01-multi-user-target-cli.png](../screenshots/01-multi-user-target-cli.png)

---

## Step 3: Configure a Static IP

1. Find the interface name (usually `enp1s0` or `enp0s3`):

   ```
   ip a
   ```

2. Edit the Netplan file:

   ```
   sudo nano /etc/netplan/99_config.yaml
   ```

3. Use [configs/99_config.yaml](../configs/99_config.yaml), replacing `enp1s0` with your interface name:

   ```yaml
   network:
     version: 2
     renderer: networkd
     ethernets:
       enp1s0:
         addresses:
           - 192.168.245.5/24
         routes:
           - to: default
             via: 192.168.245.1
         nameservers:
           addresses: [192.168.245.1]
   ```

4. Restrict the file permissions (newer Netplan versions warn if they are too open), then apply:

   ```
   sudo chmod 600 /etc/netplan/99_config.yaml
   sudo netplan apply
   ```

5. Verify the address:

   ```
   $ ip address
   ... inet 192.168.245.5/24 ...
   ```

Screenshot: [02-static-ip-applied.png](../screenshots/02-static-ip-applied.png)

---

## Step 4: Configure Hostname Resolution

Edit `/etc/hosts` on **both** the Ubuntu VM and the host machine and add:

```
192.168.245.5   test-ubuntu
```

Test connectivity, internet access and name resolution:

```
ping -c 2 192.168.245.1
ping -c 2 google.com
ping -c 2 test-ubuntu
```

---

## Step 5: Update the System and Install Packages

```
sudo apt update && sudo apt upgrade
sudo apt install apache2 php php-mysql mariadb-server wordpress nftables
```

Optional, for testing from the command line:

```
sudo apt install lynx curl
```

| Package | Purpose |
|---|---|
| `apache2` | Web server |
| `php` | Server-side scripting language |
| `php-mysql` | PHP extension for MySQL/MariaDB |
| `mariadb-server` | Database server |
| `wordpress` | Content management system |
| `nftables` | Firewall |

---

## Step 6: Switch from UFW to nftables

Stop and disable UFW, then enable nftables:

```
sudo systemctl stop ufw
sudo systemctl disable ufw
sudo systemctl start nftables
sudo systemctl enable nftables
```

---

## Step 7: Configure the Firewall Rules

1. Look up the ports for HTTP and SSH:

   ```
   grep http /etc/services | head
   grep ssh /etc/services | head
   ```

2. Run the firewall script, which applies the rules and saves them so they survive a reboot:

   ```
   ./scripts/firewall-rules.sh
   ```

   Run it once; running it again adds duplicate rules. The script runs these rules (the same rules typed by hand):

   ```
   sudo iptables -A INPUT -i lo -j ACCEPT                                 # loopback
   sudo iptables -A INPUT -p tcp --dport 80 -j ACCEPT                     # HTTP
   sudo iptables -A INPUT -p tcp --dport 22 -j ACCEPT                     # SSH
   sudo iptables -A INPUT -m state --state ESTABLISHED,RELATED -j ACCEPT  # return traffic
   sudo iptables -A INPUT -p udp --dport 53 -j ACCEPT                     # DNS for apt
   sudo iptables -P INPUT DROP                                            # default deny
   ```

   Add the accept rules **before** setting the policy to `DROP`, or you lock yourself out.

3. Verify the rules:

   ```
   sudo iptables -L -v -n
   sudo nft list ruleset
   ```

   On Ubuntu, `iptables` writes into nftables, so both commands show the same rules.

Screenshot: [03-firewall-rules.png](../screenshots/03-firewall-rules.png)

> **Saving the rules:** the script writes the ruleset to `/etc/nftables.conf`, which `nftables.service` loads at boot. The original `iptables-save > /etc/iptables/rules.v4` approach needs the separate `iptables-persistent` package and would not survive a reboot on its own.

---

## Step 8: Check Apache

```
sudo systemctl status apache2
sudo systemctl enable apache2
sudo systemctl start apache2
```

The service should show `active (running)` and `enabled`.

Screenshot: [04-apache-running.png](../screenshots/04-apache-running.png)

---

## Step 9: Test Apache

From the VM:

```
lynx http://localhost
```

From the host machine, open Firefox and browse to `http://192.168.245.5`. The Apache2 Ubuntu default page should load.

---

## Step 10: Check MariaDB

```
sudo systemctl status mariadb
sudo systemctl enable mariadb
sudo systemctl start mariadb
```

Screenshot: [05-mariadb-running.png](../screenshots/05-mariadb-running.png)

---

## Step 11: Secure MariaDB

```
sudo mysql_secure_installation
```

| Prompt | Answer |
|---|---|
| Enter current password for root | Press Enter (none set yet) |
| Switch to unix_socket authentication | **N** |
| Change the root password | **Y**, then enter a strong `<root-password>` |
| Remove anonymous users | **Y** |
| Disallow root login remotely | **Y** |
| Remove test database and access to it | **Y** |
| Reload privilege tables now | **Y** |

---

## Step 12: Create the WordPress Database and User

1. Edit [configs/database-setup.sql](../configs/database-setup.sql) and replace `CHANGE_ME_STRONG_PASSWORD` with a strong password.
2. Run it as the MariaDB root user:

   ```
   mysql -u root -p < configs/database-setup.sql
   ```

   The file contains:

   ```sql
   CREATE DATABASE IF NOT EXISTS myblog;
   CREATE USER IF NOT EXISTS 'wpuser'@'localhost' IDENTIFIED BY 'CHANGE_ME_STRONG_PASSWORD';
   GRANT ALL PRIVILEGES ON myblog.* TO 'wpuser'@'localhost';
   FLUSH PRIVILEGES;
   ```

3. Verify:

   ```
   $ mysql -h localhost -u root -p -e "SHOW DATABASES;"
   ... myblog ...
   ```

---

## Step 13: Create the Apache Virtual Host

1. Copy [configs/wordpress.conf](../configs/wordpress.conf) to `/etc/apache2/sites-available/wordpress.conf`:

   ```apache
   Alias /blog /usr/share/wordpress

   <Directory /usr/share/wordpress>
       Options FollowSymLinks
       AllowOverride Limit Options FileInfo
       DirectoryIndex index.php
       Require all granted
   </Directory>

   <Directory /usr/share/wordpress/wp-content>
       Options FollowSymLinks
       Require all granted
   </Directory>
   ```

2. Enable the site and restart Apache:

   ```
   sudo a2ensite wordpress
   sudo systemctl restart apache2
   ```

---

## Step 14: Configure the WordPress Database Connection

The WordPress package reads `/etc/wordpress/config-<host>.php`, where `<host>` is the host name in the browser's URL. Create the file for your host name:

```
sudo nano /etc/wordpress/config-test-ubuntu.php
```

Use [configs/config-test-ubuntu.php](../configs/config-test-ubuntu.php) with the password from Step 12:

```php
<?php
define('DB_NAME', 'myblog');
define('DB_USER', 'wpuser');
define('DB_PASSWORD', 'CHANGE_ME_STRONG_PASSWORD');
define('DB_HOST', 'localhost');
define('WP_CONTENT_DIR', '/usr/share/wordpress/wp-content');
?>
```

---

## Step 15: Complete the WordPress Installation

From the host machine, open `http://test-ubuntu/blog/wp-admin/install.php` and fill in the form.

| Field | Value |
|---|---|
| Site Title | `test-ubuntu's blog` (or any title) |
| Username | Your WordPress administrator name |
| Password | A strong password (store it safely) |
| Your Email | Your email address |
| Search engine visibility | Discourage search engines (recommended for a lab) |

Select **Install WordPress**. A "Success!" page confirms it.

Screenshot: [06-wordpress-install-form.png](../screenshots/06-wordpress-install-form.png)

---

## Step 16: Publish a Post and Verify

1. Sign in at `http://test-ubuntu/blog/wp-admin`.
2. Publish a post titled **"LAMP Stack Components and Installation Journey"** covering:
   - What Apache, PHP, MariaDB and WordPress are
   - The problems you ran into and how you solved them
3. Confirm the blog loads by host name at `http://test-ubuntu/blog/`.
4. Run the verification script:

   ```
   sudo ./scripts/verify-lamp-stack.sh test-ubuntu 192.168.245.5
   ```

Screenshots: [07-wordpress-dashboard.png](../screenshots/07-wordpress-dashboard.png), [08-wordpress-settings-hostname-url.png](../screenshots/08-wordpress-settings-hostname-url.png), [09-blog-post-write-up.png](../screenshots/09-blog-post-write-up.png)

Continue with [verification.md](verification.md).
