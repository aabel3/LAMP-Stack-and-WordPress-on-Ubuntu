# Troubleshooting

## `netplan apply` fails or warns

**Symptoms:** an error after `sudo netplan apply`, or a warning that the file permissions are too open.

**Fix, in order:**
1. Check the indentation. YAML uses spaces, never tabs.
2. Check the interface name matches `ip a` (it may be `enp0s3` instead of `enp1s0`).
3. Restrict the file permissions if netplan warns about them:
   ```
   sudo chmod 600 /etc/netplan/99_config.yaml
   ```
4. Try the configuration safely before applying it permanently:
   ```
   sudo netplan try
   ```

## Host name does not resolve

**Fix:**
1. Confirm the line `192.168.245.5   test-ubuntu` is in `/etc/hosts` on **both** the VM and the host machine.
2. Test with `ping test-ubuntu` from each side.
3. If the host still cannot reach the VM, check the VM's network mode (bridged or the network that contains `192.168.245.0/24`).

## Cannot reach Apache from the host

**Fix, in order:**
1. Confirm Apache is listening:
   ```
   sudo ss -tlnp | grep :80
   ```
2. Check the firewall allows port 80:
   ```
   sudo iptables -L -v -n
   ```
3. Test from the VM first (`lynx http://localhost`). If that works, the problem is the firewall or the network, not Apache.
4. Confirm the host can reach the VM: `ping 192.168.245.5`. The firewall does not allow ping requests in, so a failed ping from the host is expected; use the browser instead.

## Firewall rules are lost after a reboot

**Cause:** the rules were created but not saved where nftables loads them from.

**Fix:** run [scripts/firewall-rules.sh](../scripts/firewall-rules.sh), or save the current rules by hand:
```
sudo cp -n /etc/nftables.conf /etc/nftables.conf.bak
{ echo "flush ruleset"; sudo nft list ruleset; } | sudo tee /etc/nftables.conf > /dev/null
sudo systemctl enable --now nftables
```

## `systemctl status` warns that the unit file changed on disk

**Symptom:** "The unit file, source configuration file or drop-ins of apache2.service changed on disk. Run 'systemctl daemon-reload'".

**Fix:** it is harmless, and the service is still running. Clear it with:
```
sudo systemctl daemon-reload
```

## Apache warns about the server's fully qualified domain name

**Symptom:** "Could not reliably determine the server's fully qualified domain name".

**Fix:** it is harmless. Set a server name to silence it:
```
echo "ServerName test-ubuntu" | sudo tee /etc/apache2/conf-available/servername.conf
sudo a2enconf servername
sudo systemctl reload apache2
```

## WordPress: "Error establishing a database connection" or a 404 page

**Fix, in order:**
1. Confirm the config file name matches the host name in the URL. The Ubuntu package loads `/etc/wordpress/config-<host>.php`, so opening the site by IP address needs a file named for the IP, and opening it by host name needs `config-test-ubuntu.php`.
2. Confirm the settings in the file match the database:
   ```
   mysql -u wpuser -p myblog -e "SELECT 1;"
   ```
3. Confirm MariaDB is running: `sudo systemctl status mariadb`.
4. Confirm `wordpress.conf` is enabled and Apache was restarted:
   ```
   sudo a2ensite wordpress
   sudo systemctl restart apache2
   ```

## MariaDB: "Access denied for user"

**Fix:**
1. Use `-p` and type the password you set in `mysql_secure_installation`. The root account was left on password authentication, so `sudo mysql` without a password is not enough.
2. Check the user and password match [database-setup.sql](../configs/database-setup.sql) and the WordPress config file.
3. Check the grant exists:
   ```
   mysql -u root -p -e "SHOW GRANTS FOR 'wpuser'@'localhost';"
   ```
