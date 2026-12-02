#!/bin/bash
# verify-lamp-stack.sh
# LAMP stack on Ubuntu lab: configuration checks
#
# Checks:
#   1. Boot target: default target is multi-user.target (CLI)
#   2. Network: static IP applied, host name resolves to it
#   3. Firewall: nftables enabled, input policy drop, HTTP and SSH allowed
#   4. Apache: running and enabled at boot
#   5. MariaDB: running and enabled at boot
#   6. WordPress: virtual host enabled, database config present, blog answers
#
# Usage:   sudo ./verify-lamp-stack.sh [hostname] [ip]
# Example: sudo ./verify-lamp-stack.sh test-ubuntu 192.168.245.5
#
# Written by: Avraham Abel

HOST="${1:-$(hostname)}"
IP="${2:-192.168.245.5}"
PASS=0
FAIL=0

if [[ $EUID -ne 0 ]]; then
    echo "Run as root (needed to read the firewall ruleset): sudo $0"
    exit 2
fi

check() {
    local desc="$1"; shift
    if "$@" &>/dev/null; then
        printf '[ OK ]   %s\n' "$desc"; PASS=$((PASS + 1))
    else
        printf '[FAIL]   %s\n' "$desc"; FAIL=$((FAIL + 1))
    fi
}

# --- Splash screen -----------------------------------------------------------
printf '#%.0s' {1..50}; echo
echo "  LAMP stack verification"
echo "  Host: $HOST   IP: $IP"
printf '#%.0s' {1..50}; echo

# --- 1. Boot target ----------------------------------------------------------
echo; echo "1. Boot target"
check "Default target is multi-user.target" test "$(systemctl get-default)" = "multi-user.target"

# --- 2. Network --------------------------------------------------------------
echo; echo "2. Network"
check "Static IP $IP/24 is applied" bash -c "ip -4 -o addr show | grep -q 'inet $IP/24'"
check "$HOST resolves to $IP" bash -c "getent hosts '$HOST' | grep -q '^$IP'"

# --- 3. Firewall -------------------------------------------------------------
echo; echo "3. Firewall"
check "nftables is enabled at boot" systemctl is-enabled --quiet nftables
check "Input policy is drop" bash -c "nft list ruleset | grep -q 'policy drop'"
check "HTTP (tcp/80) is allowed" bash -c "nft list ruleset | grep -Eq 'dport 80 .*accept'"
check "SSH (tcp/22) is allowed" bash -c "nft list ruleset | grep -Eq 'dport 22 .*accept'"

# --- 4. Apache ---------------------------------------------------------------
echo; echo "4. Apache"
check "apache2 is running" systemctl is-active --quiet apache2
check "apache2 is enabled at boot" systemctl is-enabled --quiet apache2

# --- 5. MariaDB --------------------------------------------------------------
echo; echo "5. MariaDB"
check "mariadb is running" systemctl is-active --quiet mariadb
check "mariadb is enabled at boot" systemctl is-enabled --quiet mariadb

# --- 6. WordPress ------------------------------------------------------------
echo; echo "6. WordPress"
check "WordPress virtual host is enabled" test -e /etc/apache2/sites-enabled/wordpress.conf
check "/etc/wordpress/config-$HOST.php defines the database" bash -c "grep -q DB_NAME '/etc/wordpress/config-$HOST.php'"
check "http://$HOST/blog/ answers (200, 301 or 302)" bash -c "curl -s -o /dev/null -w '%{http_code}' --max-time 10 'http://$HOST/blog/' | grep -Eq '^(200|301|302)$'"

# --- Result ------------------------------------------------------------------
echo
echo "Result: $PASS passed, $FAIL failed"
exit "$FAIL"
