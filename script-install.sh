#!/usr/bin/env bash
set -euo pipefail

if [[ "$EUID" -ne 0 ]]; then
  echo "Execute com sudo: sudo ./script-install.sh" >&2
  exit 1
fi

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WEB_DIR="/var/www/html"
MONITOR_SCRIPT="/usr/local/bin/monitoramento.sh"
ENV_DEST="/etc/monitoramento.env"
CRON_FILE="/etc/cron.d/monitoramento-nginx"

[[ -f "$REPO_DIR/docs/index.html" ]] || { echo "docs/index.html ausente" >&2; exit 1; }
[[ -f "$REPO_DIR/etapas/monitoramento.sh" ]] || { echo "Script de monitoramento ausente" >&2; exit 1; }

apt-get update
apt-get install -y nginx curl cron python3
install -d -m 755 "$WEB_DIR"
install -m 644 "$REPO_DIR/docs/index.html" "$WEB_DIR/index.html"
install -m 644 "$REPO_DIR/docs/style.css" "$WEB_DIR/style.css"
install -m 644 "$REPO_DIR/docs/script.js" "$WEB_DIR/script.js"
install -m 755 "$REPO_DIR/etapas/monitoramento.sh" "$MONITOR_SCRIPT"

if [[ ! -f "$ENV_DEST" ]]; then
  install -m 600 "$REPO_DIR/.env.example" "$ENV_DEST"
fi
touch /var/log/monitoramento.log
chmod 640 /var/log/monitoramento.log

printf '* * * * * root /usr/bin/flock -n /run/monitoramento-nginx.lock %s\n' \
  "$MONITOR_SCRIPT" > "$CRON_FILE"
chmod 644 "$CRON_FILE"

systemctl enable --now nginx cron
systemctl restart nginx cron

echo "Instalação concluída. Revise $ENV_DEST e execute $MONITOR_SCRIPT para testar."
