#!/bin/bash
# firewall-rules.sh
# LAMP stack lab: allow HTTP and SSH, drop everything else, and save the rules.
# Run once after switching from UFW to nftables. Re-running adds duplicate rules.
#
# Usage: ./firewall-rules.sh
#
# Written by: Avraham Abel

# Allow loopback traffic
sudo iptables -A INPUT -i lo -j ACCEPT

# Allow HTTP traffic (port 80)
sudo iptables -A INPUT -p tcp --dport 80 -j ACCEPT

# Allow SSH traffic (port 22)
sudo iptables -A INPUT -p tcp --dport 22 -j ACCEPT

# Allow established connections
sudo iptables -A INPUT -m state --state ESTABLISHED,RELATED -j ACCEPT

# Allow DNS for apt
sudo iptables -A INPUT -p udp --dport 53 -j ACCEPT

# Set default policy to DROP
sudo iptables -P INPUT DROP

# Save the rules so they load at boot (iptables writes into nftables)
sudo cp -n /etc/nftables.conf /etc/nftables.conf.bak
{ echo "flush ruleset"; sudo nft list ruleset; } | sudo tee /etc/nftables.conf > /dev/null
sudo systemctl enable --now nftables

# Show the result
sudo iptables -L -v -n
