# Verification

Run these checks after the build is complete. The scripted version is [`scripts/verify-lamp-stack.sh`](../scripts/verify-lamp-stack.sh).

## Test 1: Boot target

```
$ systemctl get-default
multi-user.target
```

## Test 2: Static IP and name resolution

```
$ ip address
... inet 192.168.245.5/24 ...

$ ping -c 2 192.168.245.1
$ ping -c 2 google.com
$ ping -c 2 test-ubuntu
```

All three pings should succeed.

## Test 3: Firewall

```
$ sudo iptables -L -v -n
Chain INPUT (policy DROP ...)
 ACCEPT  tcp  dpt:80
 ACCEPT  tcp  dpt:22
 ACCEPT  state RELATED,ESTABLISHED
 ACCEPT  udp  dpt:53

$ sudo nft list ruleset
(the same rules, in nftables form)
```

To confirm the rules survive a reboot, restart the VM and run the commands again.

## Test 4: Apache

```
$ sudo systemctl status apache2
Active: active (running)
Loaded: ... enabled ...
```

- From the VM: `lynx http://localhost`
- From the host: browse to `http://192.168.245.5`. The Apache2 Ubuntu default page should load.

## Test 5: MariaDB

```
$ sudo systemctl status mariadb
Active: active (running)

$ mysql -h localhost -u root -p -e "SHOW DATABASES;"
... myblog ...
```

## Test 6: WordPress

1. From the host, browse to `http://test-ubuntu/blog/`. The site loads.
2. Open `http://test-ubuntu/blog/wp-admin` and sign in. The dashboard loads.
3. Open **Settings → General** and confirm both the WordPress Address and Site Address are `http://test-ubuntu/blog`.

## Final Checklist

### System and network
- [ ] Default target is `multi-user.target`
- [ ] Static IP `192.168.245.5/24` is applied
- [ ] The host name resolves from the VM and the host
- [ ] The VM can reach the gateway and the internet

### Firewall
- [ ] UFW is stopped and disabled
- [ ] nftables is running and enabled at boot
- [ ] The input policy is drop
- [ ] HTTP, SSH, established/related and DNS traffic are allowed
- [ ] The ruleset is saved in `/etc/nftables.conf`

### Web and database
- [ ] Apache is running and enabled at boot
- [ ] The Apache default page loads from the VM and the host
- [ ] MariaDB is running and enabled at boot
- [ ] `mysql_secure_installation` is complete
- [ ] Database `myblog` and user `wpuser` exist

### WordPress
- [ ] `wordpress.conf` is enabled and Apache is restarted
- [ ] `/etc/wordpress/config-<hostname>.php` exists with the correct settings
- [ ] The install form is complete and the dashboard loads
- [ ] The blog opens by host name at `http://test-ubuntu/blog/`
- [ ] A post documenting the stack is published

### Script
- [ ] `sudo ./scripts/verify-lamp-stack.sh` reports 0 failed
