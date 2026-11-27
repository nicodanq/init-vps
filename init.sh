sudo apt update

# install fail 2 ban
systemctl start fail2ban
systemctl enable fail2ban
systemctl status fail2ban
