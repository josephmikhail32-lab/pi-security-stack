#!/bin/bash
# harden.sh — System hardening for Ubuntu 24.04 on Raspberry Pi
# Run as root (sudo ./harden.sh)
# Tested on: Ubuntu 24.04 LTS arm64

set -e

LAN_SUBNET="<YOUR_LAN_SUBNET>"
TAILSCALE_SUBNET="100.64.0.0/10"

echo "=== 1. UFW Firewall ==="
apt-get install -y ufw

ufw --force reset
ufw default deny incoming
ufw default allow outgoing

# SSH
ufw allow from "$LAN_SUBNET" to any port 22 comment "SSH from LAN"
ufw allow from "$TAILSCALE_SUBNET" to any port 22 comment "SSH from Tailscale"

# All services — LAN and Tailscale only
ufw allow from "$LAN_SUBNET" comment "LAN services"
ufw allow from "$TAILSCALE_SUBNET" comment "Tailscale services"

# DNS (AdGuard needs port 53 open for LAN devices)
ufw allow 53 comment "AdGuard DNS"

ufw --force enable
ufw status numbered
echo "UFW: done"

echo ""
echo "=== 2. AppArmor ==="
apt-get install -y apparmor apparmor-utils
systemctl enable apparmor
systemctl start apparmor
aa-enforce /etc/apparmor.d/* 2>/dev/null || true
echo "AppArmor: $(aa-status --enabled 2>/dev/null && echo enabled || echo check manually)"

echo ""
echo "=== 3. Unattended upgrades ==="
apt-get install -y unattended-upgrades
dpkg-reconfigure -f noninteractive unattended-upgrades
echo "Unattended upgrades: done"

echo ""
echo "=== 4. fail2ban ==="
apt-get install -y fail2ban

cat > /etc/fail2ban/jail.local << 'EOF'
[sshd]
enabled = true
port = ssh
filter = sshd
logpath = /var/log/auth.log
maxretry = 5
findtime = 600
bantime = 600
EOF

systemctl enable fail2ban
systemctl restart fail2ban
sleep 3
fail2ban-client status sshd 2>/dev/null || fail2ban-client status
echo "fail2ban: done"

echo ""
echo "=== 5. auditd ==="
apt-get install -y auditd audispd-plugins
systemctl enable auditd
systemctl start auditd
echo "auditd: done"

echo ""
echo "=== Status ==="
echo -n "Services: "
systemctl is-active ssh ufw apparmor fail2ban auditd 2>/dev/null | tr '\n' ' '
echo ""
echo ""
echo "=== HARDENING COMPLETE ==="
