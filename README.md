# pi-security-stack

Network security and system hardening for a Raspberry Pi homelab. Covers firewall, intrusion prevention, DNS filtering, VPN, and audit logging.

## Stack

| Layer | Tool | What it does |
|---|---|---|
| DNS filtering | AdGuard Home | Blocks ads and trackers for every device on the network |
| VPN overlay | Tailscale | Zero-config WireGuard mesh — access all services remotely |
| Firewall | UFW | Restricts inbound to SSH, LAN services, and Tailscale only |
| Intrusion prevention | fail2ban | Bans IPs after repeated failed SSH attempts |
| Mandatory access control | AppArmor | Limits what processes can access |
| Audit logging | auditd | Logs privileged operations to `/var/log/audit/` |
| Auto-patching | unattended-upgrades | Applies security updates automatically |

## Architecture

```
Internet
   │
   ▼
Router
   │  DNS forwarded to Pi
   ▼
Raspberry Pi 4
   ├── UFW: allow SSH from LAN + Tailscale only
   ├── fail2ban: watching SSH
   ├── AppArmor: enforcing
   ├── auditd: logging
   └── LXD container: homelab
       └── Docker: AdGuard Home (port 53, network_mode: host)
          upstream DNS → 1.1.1.1 (Cloudflare)

Tailscale mesh
   ├── Pi: <pi-tailscale-ip>
   └── Other devices: <device-tailscale-ip>
```

## UFW Rules

```
# Applied on the Pi host
ufw default deny incoming
ufw default allow outgoing
ufw allow from <YOUR_LAN_SUBNET> to any port 22    # SSH — LAN only
ufw allow from 100.64.0.0/10 to any port 22     # SSH — Tailscale
ufw allow from <YOUR_LAN_SUBNET>                   # All LAN traffic to services
ufw allow from 100.64.0.0/10                    # All Tailscale traffic
ufw allow 53                                    # DNS (AdGuard)
ufw allow 80                                    # AdGuard web UI
```

## AdGuard Home

- Runs in Docker with `network_mode: host` so it can bind port 53
- Upstream DNS: `1.1.1.1` (Cloudflare DoH)
- Router WAN DNS set to Pi IP so all LAN devices route through it
- Blocklists: default AdGuard DNS + OISD

## fail2ban

Default SSH jail is active. After 5 failed attempts in 600 seconds, the IP is banned for 600 seconds.

Config: `/etc/fail2ban/jail.local`

```ini
[sshd]
enabled = true
port = ssh
filter = sshd
logpath = /var/log/auth.log
maxretry = 5
findtime = 600
bantime = 600
```

## Tailscale

Access any homelab service from anywhere without port-forwarding or a VPN server:

```bash
# Install on Pi
curl -fsSL https://tailscale.com/install.sh | sh
sudo tailscale up
```

MagicDNS is enabled. Services are reachable at `http://<hostname>:PORT` from any Tailscale device.

## Hardening Script

`scripts/harden.sh` runs all hardening steps in sequence on a fresh Ubuntu 24.04 Pi:

1. UFW setup with LAN + Tailscale rules
2. AppArmor enforce mode
3. unattended-upgrades
4. fail2ban install and enable
5. auditd install and enable

```bash
chmod +x scripts/harden.sh
sudo ./scripts/harden.sh
```

## Threat Model

This setup is designed for a home network where:

- The Pi has no public-facing ports (all remote access goes through Tailscale)
- Whole-house DNS filtering runs through AdGuard so IoT devices cannot beacon out
- SSH is locked to LAN and Tailscale subnets
- Local services are LAN-only — never exposed to the public internet

