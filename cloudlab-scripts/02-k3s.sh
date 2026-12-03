#!/bin/bash
# Platform 2: Kubernetes (k3s) -> http://VM-IP:30080
set -e
curl -sfL https://get.k3s.io | INSTALL_K3S_EXEC="--disable traefik --write-kubeconfig-mode 644" sh -
sleep 30
K="sudo k3s kubectl"
$K create configmap portfolio-site --from-file=index.html=$HOME/site/index.html
cat <<'YAML' | $K apply -f -
apiVersion: apps/v1
kind: Deployment
metadata: {name: portfolio-web}
spec:
  replicas: 2
  selector: {matchLabels: {app: portfolio-web}}
  template:
    metadata: {labels: {app: portfolio-web}}
    spec:
      containers:
      - name: nginx
        image: nginx:alpine
        ports: [{containerPort: 80}]
        volumeMounts: [{name: site, mountPath: /usr/share/nginx/html}]
      volumes: [{name: site, configMap: {name: portfolio-site}}]
---
apiVersion: v1
kind: Service
metadata: {name: portfolio-web}
spec:
  type: NodePort
  selector: {app: portfolio-web}
  ports: [{port: 80, targetPort: 80, nodePort: 30080}]
YAML
$K rollout status deployment/portfolio-web --timeout=300s
$K get nodes,pods,svc
echo "K3S DONE -> http://$(hostname -I | awk '{print $1}'):30080"
