#!/bin/bash
# Base setup: passwordless sudo, packages, shared folder mount
set -e
echo "$USER ALL=(ALL) NOPASSWD: ALL" | sudo tee /etc/sudoers.d/90-$USER >/dev/null
sudo apt-get update
sudo apt-get install -y open-vm-tools git curl socat net-tools
sudo mkdir -p /mnt/hgfs
grep -q hgfs /etc/fstab || echo ".host:/ /mnt/hgfs fuse.vmhgfs-fuse allow_other,defaults 0 0" | sudo tee -a /etc/fstab
sudo mount -a || sudo vmhgfs-fuse .host:/ /mnt/hgfs -o allow_other
mkdir -p ~/site && cp /mnt/hgfs/wajiha-portfolio/index.html ~/site/index.html
echo "BASE DONE. VM IP: $(hostname -I | awk '{print $1}')"
