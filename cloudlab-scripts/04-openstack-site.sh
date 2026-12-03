#!/bin/bash
# Deploy portfolio on an OpenStack instance, expose on http://VM-IP:8081
set -e
cp ~/site/index.html /tmp/index.html && chmod 644 /tmp/index.html
sudo -u stack -i bash <<'INNER'
set -e
source ~/devstack/openrc admin admin
cd ~
[ -f noble-arm64.img ] || curl -L -o noble-arm64.img https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-arm64.img
openstack image show ubuntu-noble >/dev/null 2>&1 || openstack image create ubuntu-noble --file noble-arm64.img --disk-format qcow2 --container-format bare --public
openstack security group rule create default --proto tcp --dst-port 80 2>/dev/null || true
openstack security group rule create default --proto tcp --dst-port 22 2>/dev/null || true
openstack security group rule create default --proto icmp 2>/dev/null || true
B64=$(base64 -w0 /tmp/index.html)
cat > web.yaml <<YAML
#cloud-config
write_files:
  - path: /srv/site/index.html
    encoding: b64
    content: $B64
  - path: /etc/systemd/system/portfolio.service
    content: |
      [Unit]
      Description=Portfolio web server
      After=network.target
      [Service]
      WorkingDirectory=/srv/site
      ExecStart=/usr/bin/python3 -m http.server 80
      Restart=always
      [Install]
      WantedBy=multi-user.target
runcmd:
  - systemctl daemon-reload
  - systemctl enable --now portfolio.service
YAML
openstack server show portfolio-web >/dev/null 2>&1 || openstack server create --image ubuntu-noble --flavor m1.small --network private --user-data web.yaml --wait portfolio-web
FIP=$(openstack floating ip create public -f value -c floating_ip_address)
openstack server add floating ip portfolio-web $FIP
echo $FIP > ~/fip.txt
openstack server list
INNER
FIP=$(sudo cat /opt/stack/fip.txt)
sudo tee /etc/systemd/system/os-forward.service >/dev/null <<UNIT
[Unit]
Description=Forward 8081 to OpenStack instance
After=network.target
[Service]
ExecStart=/usr/bin/socat TCP-LISTEN:8081,fork,reuseaddr TCP:$FIP:80
Restart=always
[Install]
WantedBy=multi-user.target
UNIT
sudo systemctl daemon-reload && sudo systemctl enable --now os-forward
echo "OPENSTACK SITE -> instance $FIP, open http://$(hostname -I | awk '{print $1}'):8081 (boot under emulation can take 5-10 min)"
