#!/bin/bash
# ufw-rules.sh — UFW rule set for a Pi homelab
# No public ports. All remote access via Tailscale.
# Run as root.

LAN="<YOUR_LAN_SUBNET>"
TAILSCALE="100.64.0.0/10"

ufw --force reset
ufw default deny incoming
ufw default allow outgoing

ufw allow from $LAN to any port 22 comment "SSH LAN"
ufw allow from $TAILSCALE to any port 22 comment "SSH Tailscale"
ufw allow from $LAN comment "LAN services"
ufw allow from $TAILSCALE comment "Tailscale services"
ufw allow 53 comment "DNS (AdGuard)"

ufw --force enable
ufw status numbered
