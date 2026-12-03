#!/bin/bash
# Platform 3: OpenStack (DevStack, QEMU emulation) - run as normal user
set -e
IP=$(hostname -I | awk '{print $1}')
sudo useradd -s /bin/bash -d /opt/stack -m stack 2>/dev/null || true
sudo chmod +x /opt/stack
echo "stack ALL=(ALL) NOPASSWD: ALL" | sudo tee /etc/sudoers.d/stack >/dev/null
sudo apt-get install -y qemu-efi-aarch64
sudo -u stack -i bash -c "[ -d devstack ] || git clone https://opendev.org/openstack/devstack"
sudo -u stack tee /opt/stack/devstack/local.conf >/dev/null <<CONF
[[local|localrc]]
ADMIN_PASSWORD=secret
DATABASE_PASSWORD=secret
RABBIT_PASSWORD=secret
SERVICE_PASSWORD=secret
HOST_IP=$IP
LIBVIRT_TYPE=qemu
FORCE=yes
CONF
sudo -u stack -i bash -c "cd devstack && ./stack.sh" 2>&1 | tee ~/devstack-install.log
echo "DEVSTACK INSTALL FINISHED -> Horizon: http://$IP/dashboard (admin / secret)"
