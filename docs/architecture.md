# Architecture

Reference tables for the LAMP server. The diagram is in [images/architecture.svg](images/architecture.svg).

## Components

| Layer | Component | Role |
|---|---|---|
| OS | Ubuntu 24.04 LTS | Runs headless (`multi-user.target`) in a QEMU/KVM VM |
| Network | Netplan (networkd) | Static IP `192.168.245.5/24` |
| Firewall | nftables (rules created with iptables syntax) | Default-deny input policy |
| Web server | Apache 2.4 + PHP (`php-mysql`) | Serves WordPress at `/blog` |
| Database | MariaDB | Stores the `myblog` database |
| Application | WordPress (Ubuntu package) | Blog / content management system |

## Packages

```
sudo apt install apache2 php php-mysql mariadb-server wordpress nftables
```

Optional: `lynx` for testing from the command line, `curl` for the verification script.

## Network

| Item | Value |
|---|---|
| Hostname | `test-ubuntu` |
| Static IP | `192.168.245.5/24` |
| Gateway and DNS | `192.168.245.1` |
| Name resolution | `/etc/hosts` on the VM and on the host machine |

## Firewall (input chain)

| Rule | Purpose |
|---|---|
| Policy `DROP` | Default deny |
| `lo` accept | Loopback traffic |
| tcp 80 accept | HTTP |
| tcp 22 accept | SSH |
| `ESTABLISHED,RELATED` accept | Replies to connections the server started |
| udp 53 accept | DNS replies, so `apt` works |

## Files and Paths

| Path | Purpose | Source in this repo |
|---|---|---|
| `/etc/netplan/99_config.yaml` | Static IP | [configs/99_config.yaml](../configs/99_config.yaml) |
| `/etc/hosts` | Host name resolution | Setup Step 4 |
| `/etc/nftables.conf` | Saved firewall ruleset (loaded at boot) | Written by [scripts/firewall-rules.sh](../scripts/firewall-rules.sh) |
| `/etc/apache2/sites-available/wordpress.conf` | `/blog` virtual host | [configs/wordpress.conf](../configs/wordpress.conf) |
| `/etc/wordpress/config-test-ubuntu.php` | WordPress database settings | [configs/config-test-ubuntu.php](../configs/config-test-ubuntu.php) |
| `/usr/share/wordpress` | WordPress files (from the package) | n/a |

## Accounts

| Account | Where | Notes |
|---|---|---|
| MariaDB `root` | Database | Password set with `mysql_secure_installation`; unix_socket authentication left off |
| `wpuser`@`localhost` | Database | Full rights on `myblog` only; created by [database-setup.sql](../configs/database-setup.sql) |
| WordPress administrator | WordPress | Created in the install form |

All passwords are placeholders in this repo. Use strong, unique values.
