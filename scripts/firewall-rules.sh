#!/bin/bash
# firewall-rules.sh
# LAMP stack on Ubuntu lab: host firewall (nftables backend)
#
# Sets the INPUT policy to DROP and allows:
#   1. Loopback traffic
#   2. HTTP (tcp/80)
#   3. SSH (tcp/22)
#   4. Return traffic for established and related connections
#   5. DNS replies (udp/53), so apt keeps working
# Then saves the ruleset so nftables loads it at boot.
#
# Usage:   sudo ./firewall-rules.sh
# Example: sudo ./firewall-rules.sh
#
# Written by: Avraham Abel

if [[ $EUID -ne 0 ]]; then
    echo "Run as root: sudo $0"
    exit 2
fi

# --- Splash screen -----------------------------------------------------------
printf '#%.0s' {1..50}; echo
echo "  LAMP lab - firewall rules"
printf '#%.0s' {1..50}; echo

# --- 1. Reset the INPUT chain ------------------------------------------------
# Policy is set to ACCEPT first so a remote (SSH) session is never cut off
# while the chain is rebuilt.
echo "1. Resetting INPUT chain"
iptables -P INPUT ACCEPT
iptables -F INPUT

# --- 2. Allow rules ----------------------------------------------------------
echo "2. Adding allow rules"
iptables -A INPUT -i lo -j ACCEPT                                    # loopback
iptables -A INPUT -p tcp --dport 80 -j ACCEPT                        # HTTP
iptables -A INPUT -p tcp --dport 22 -j ACCEPT                        # SSH
iptables -A INPUT -m state --state ESTABLISHED,RELATED -j ACCEPT     # return traffic
iptables -A INPUT -p udp --dport 53 -j ACCEPT                        # DNS for apt

# --- 3. Default policy -------------------------------------------------------
echo "3. Setting default policy to DROP"
iptables -P INPUT DROP

# --- 4. Persist the ruleset --------------------------------------------------
# iptables on Ubuntu writes into nftables, so the nft ruleset is what must be
# saved. nftables.service reloads /etc/nftables.conf at boot.
echo "4. Saving ruleset to /etc/nftables.conf"
cp -n /etc/nftables.conf /etc/nftables.conf.bak
{ echo "flush ruleset"; nft list ruleset; } > /etc/nftables.conf
systemctl enable --now nftables

# --- 5. Show the result ------------------------------------------------------
echo "5. Current INPUT rules"
iptables -L INPUT -v -n
