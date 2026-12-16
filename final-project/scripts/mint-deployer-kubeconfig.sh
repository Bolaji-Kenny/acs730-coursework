#!/usr/bin/env bash
set -euo pipefail
umask 077

NS="final-project"
SA="final-deployer"
CONTEXT="kind-acs730"
OUT="$HOME/.kube/final-project-deployer.config"

mkdir -p "$HOME/.kube"

SERVER=$(kubectl --context "$CONTEXT" config view \
  --minify -o jsonpath='{.clusters[0].cluster.server}')

CA=$(kubectl --context "$CONTEXT" config view \
  --raw --minify --flatten \
  -o jsonpath='{.clusters[0].cluster.certificate-authority-data}')

TOKEN=$(kubectl --context "$CONTEXT" -n "$NS" \
  create token "$SA" --duration=24h)

cat > "$OUT" <<CONFIG
apiVersion: v1
kind: Config
clusters:
- name: acs730
  cluster:
    server: $SERVER
    certificate-authority-data: $CA
users:
- name: deployer
  user:
    token: $TOKEN
contexts:
- name: final-project-deployer
  context:
    cluster: acs730
    user: deployer
    namespace: final-project
current-context: final-project-deployer
CONFIG

chmod 600 "$OUT"
echo "Deployer kubeconfig created at $OUT"
