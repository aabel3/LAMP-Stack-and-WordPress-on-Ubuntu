# LAMP Stack and WordPress on Ubuntu

A hands-on **Linux system administration** project that builds a **LAMP stack** (**Ubuntu 24.04**, **Apache**, **MariaDB** and **PHP**) and uses it to host a **WordPress** blog. The server runs headless, booting straight to the command line, with a **static IP**, local **hostname resolution**, and a **default-deny nftables firewall** that only lets HTTP and SSH in.

![Platform](https://img.shields.io/badge/Platform-Ubuntu%2024.04%20LTS-E95420)
![Stack](https://img.shields.io/badge/Stack-Apache%20%7C%20MariaDB%20%7C%20PHP%20%7C%20WordPress-2E7D32)
![Firewall](https://img.shields.io/badge/Firewall-nftables%20(default%20drop)-C62828)

**Last updated:** December 2, 2026

---

## 📚 Project Objectives

- Install Ubuntu in a virtual machine and set it to boot into CLI mode (`multi-user.target`)
- Configure a static IP address with Netplan and local hostname resolution
- Replace UFW with nftables and build a default-deny firewall that allows only HTTP and SSH
- Install and run Apache, PHP and MariaDB, and enable them at boot
- Harden MariaDB and create a dedicated database and least-privilege user for WordPress
- Publish WordPress at `/blog` through an Apache virtual host
- Complete the WordPress install and publish a post documenting the stack

---

## 🗺️ Architecture

[![LAMP stack architecture](docs/images/architecture.svg)](docs/images/architecture.svg)

---

## 📂 Repository Layout

```
Ubuntu-LAMP-Stack/
├── README.md
├── .gitignore
├── configs/
│   ├── 99_config.yaml              # Netplan static IP
│   ├── wordpress.conf              # Apache virtual host for /blog
│   ├── config-test-ubuntu.php      # WordPress database settings
│   └── database-setup.sql          # WordPress database and user
├── docs/
│   ├── images/architecture.svg
│   ├── architecture.md             # components, paths, ports and accounts
│   ├── setup.md                    # full step-by-step build (Steps 1-16)
│   ├── verification.md             # tests and final checklist
│   └── troubleshooting.md
├── screenshots/                    # evidence of the finished build
└── scripts/
    ├── firewall-rules.sh           # applies and saves the firewall rules
    └── verify-lamp-stack.sh        # checks the whole build
```

---

## 🧰 Requirements

- A hypervisor to run the VM (this build used QEMU/KVM)
- Ubuntu 24.04 LTS install media
- A network where `192.168.245.0/24` with gateway `192.168.245.1` is available, or adjust the addresses in [configs/99_config.yaml](configs/99_config.yaml)
- A host machine with a web browser to test the site
- A user with `sudo` rights on the VM

---

## ⚙️ Setup

The full walkthrough is in [docs/setup.md](docs/setup.md). The build order is:

1. **VM:** create the Ubuntu VM (full install), name it `test-ubuntu` and use the same hostname.
2. **CLI mode:** boot to the command line:

   ```
   sudo systemctl set-default multi-user.target
   sudo systemctl isolate multi-user.target
   ```

3. **Static IP:** copy [configs/99_config.yaml](configs/99_config.yaml) to `/etc/netplan/99_config.yaml`, set your interface name and run `sudo netplan apply`.
4. **Hostname resolution:** add `192.168.245.5   test-ubuntu` to `/etc/hosts` on the VM and on the host.
5. **Packages:**

   ```
   sudo apt update && sudo apt upgrade
   sudo apt install apache2 php php-mysql mariadb-server wordpress nftables
   ```

6. **Firewall:** stop and disable UFW, then run [scripts/firewall-rules.sh](scripts/firewall-rules.sh).
7. **Apache and MariaDB:** enable both at boot, run `sudo mysql_secure_installation` and create the database with [configs/database-setup.sql](configs/database-setup.sql).
8. **WordPress:** copy [configs/wordpress.conf](configs/wordpress.conf) to `/etc/apache2/sites-available/`, enable it with `sudo a2ensite wordpress`, and add the database settings from [configs/config-test-ubuntu.php](configs/config-test-ubuntu.php) to `/etc/wordpress/`.
9. **Install WordPress:** browse to `http://test-ubuntu/blog/wp-admin/install.php` and complete the form.

---

## 🖥️ Configuration

| Component | Setting |
|---|---|
| Operating system | Ubuntu 24.04 LTS, default target `multi-user.target` |
| Network | `192.168.245.5/24`, gateway and DNS `192.168.245.1` (Netplan, networkd) |
| Hostname | `test-ubuntu`, resolved through `/etc/hosts` |
| Firewall | nftables, input policy **drop**; allows tcp 80, tcp 22, established/related and udp 53 |
| Web server | Apache 2.4 with PHP; site `wordpress.conf` aliases `/blog` to `/usr/share/wordpress` |
| Database | MariaDB; database `myblog`, user `wpuser`@`localhost` |
| Application | WordPress 6.4 from the Ubuntu package, settings in `/etc/wordpress/config-test-ubuntu.php` |

---

## ✅ Usage & Verification

```
$ systemctl get-default
multi-user.target

$ sudo iptables -L -v -n
Chain INPUT (policy DROP 0 packets, 0 bytes)
...  ACCEPT  tcp  dpt:80
...  ACCEPT  tcp  dpt:22
...  ACCEPT  state RELATED,ESTABLISHED
...  ACCEPT  udp  dpt:53

$ curl -I http://test-ubuntu/blog/
HTTP/1.1 200 OK
```

Browse to `http://test-ubuntu/blog/wp-admin` from the host and sign in with the WordPress administrator account.

Or run the scripted check, which tests the whole build:

```
$ sudo ./scripts/verify-lamp-stack.sh test-ubuntu 192.168.245.5
Result: 14 passed, 0 failed
```

The full checklist is in [docs/verification.md](docs/verification.md).

---

## 🔍 How It Works

1. **Boot and network** – the server boots to the command line and brings up a static IP from Netplan. The host reaches it by name because both machines map `test-ubuntu` to `192.168.245.5` in `/etc/hosts`.
2. **Firewall** – nftables drops all incoming traffic by default. Only HTTP, SSH, replies to connections the server started, and DNS replies are accepted.
3. **Web request** – Apache receives the request on port 80 and matches the `/blog` alias from `wordpress.conf`, which points at the WordPress package in `/usr/share/wordpress`. PHP runs inside Apache.
4. **Configuration lookup** – the Ubuntu WordPress package loads `/etc/wordpress/config-<host>.php`, where `<host>` is the host name in the URL. That is why the blog must be opened by hostname.
5. **Database** – WordPress connects to MariaDB over `localhost` as `wpuser`, which only has rights on the `myblog` database.
6. **Persistence** – Apache, MariaDB and nftables are enabled at boot, and the firewall rules are saved to `/etc/nftables.conf`, so the server comes back in the same state after a reboot.

---

## 🖼️ Screenshots

| | |
|---|---|
| **CLI boot** ([01](screenshots/01-multi-user-target-cli.png))<br><img src="screenshots/01-multi-user-target-cli.png" width="420"> | **Static IP** ([02](screenshots/02-static-ip-applied.png))<br><img src="screenshots/02-static-ip-applied.png" width="420"> |
| **Firewall rules** ([03](screenshots/03-firewall-rules.png))<br><img src="screenshots/03-firewall-rules.png" width="420"> | **Apache running** ([04](screenshots/04-apache-running.png))<br><img src="screenshots/04-apache-running.png" width="420"> |
| **MariaDB running** ([05](screenshots/05-mariadb-running.png))<br><img src="screenshots/05-mariadb-running.png" width="420"> | **WordPress install** ([06](screenshots/06-wordpress-install-form.png))<br><img src="screenshots/06-wordpress-install-form.png" width="420"> |
| **WordPress dashboard** ([07](screenshots/07-wordpress-dashboard.png))<br><img src="screenshots/07-wordpress-dashboard.png" width="420"> | **Blog URL by hostname** ([08](screenshots/08-wordpress-settings-hostname-url.png))<br><img src="screenshots/08-wordpress-settings-hostname-url.png" width="420"> |
| **Write-up post** ([09](screenshots/09-blog-post-write-up.png))<br><img src="screenshots/09-blog-post-write-up.png" width="420"> | |

---

## 🔐 Security Notes

This is a lab build on a private network. Before using the same design anywhere else:

- Use strong, unique passwords for the MariaDB root account, the `wpuser` database account and the WordPress administrator. This repo uses placeholders.
- The site is served over plain HTTP. Add TLS (for example with Let's Encrypt) before exposing it.
- Keep the system and WordPress patched; the package versions here are those shipped with Ubuntu 24.04.

---

## 📖 References

- [Ubuntu Server documentation](https://ubuntu.com/server/docs)
- [Netplan documentation](https://netplan.readthedocs.io/)
- [nftables wiki](https://wiki.nftables.org/)
- [Apache HTTP Server 2.4 documentation](https://httpd.apache.org/docs/2.4/)
- [MariaDB documentation](https://mariadb.com/kb/en/documentation/)
- [WordPress documentation](https://wordpress.org/documentation/)
