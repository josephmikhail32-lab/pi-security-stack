#!/bin/bash
# setup-tailscale.sh — Install and connect Tailscale on Ubuntu
# Run as root on the Pi

set -e

echo "Installing Tailscale..."
curl -fsSL https://tailscale.com/install.sh | sh

echo ""
echo "Starting Tailscale..."
sudo tailscale up

echo ""
echo "Your Tailscale IP:"
tailscale ip -4

echo ""
echo "All devices on your network:"
tailscale status
