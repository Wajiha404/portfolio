#!/bin/bash
# Platform 1: LXD (Canonical private cloud) -> http://VM-IP:8080
set -e
sudo snap install lxd
sudo lxd init --auto
sudo lxc launch ubuntu:24.04 portfolio-web
sleep 20
sudo lxc exec portfolio-web -- bash -c "apt-get update && apt-get install -y nginx"
sudo lxc file push ~/site/index.html portfolio-web/var/www/html/index.html
sudo lxc config device add portfolio-web http proxy listen=tcp:0.0.0.0:8080 connect=tcp:127.0.0.1:80
sudo lxc config set core.https_address :8443
sudo lxc list
echo "LXD DONE -> http://$(hostname -I | awk '{print $1}'):8080   (LXD UI: https://<ip>:8443)"
