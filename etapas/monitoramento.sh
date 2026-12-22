#!/usr/bin/env bash
set -euo pipefail

ENV_FILE="${MONITOR_ENV_FILE:-/etc/monitoramento.env}"
if [[ ! -f "$ENV_FILE" ]]; then
  echo "Configuração não encontrada: $ENV_FILE" >&2
  exit 1
fi
# shellcheck disable=SC1090
source "$ENV_FILE"

: "${SITE_URL:?Defina SITE_URL}"
: "${SERVICE_NAME:?Defina SERVICE_NAME}"
LOG_FILE="${LOG_FILE:-/var/log/monitoramento.log}"
CONNECT_TIMEOUT="${CONNECT_TIMEOUT:-5}"
MAX_TIME="${MAX_TIME:-10}"
MAX_RESPONSE_TIME="${MAX_RESPONSE_TIME:-3}"

if [[ ! "$SERVICE_NAME" =~ ^[a-zA-Z0-9@_.-]+$ ]]; then
  echo "SERVICE_NAME inválido" >&2
  exit 1
fi

log() {
  printf '%s - %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$1" >> "$LOG_FILE"
}

notify() {
  [[ -n "${WEBHOOK_URL:-}" ]] || return 0
  local payload
  payload=$(printf '%s' "$1" | python3 -c 'import json,sys; print(json.dumps({"content": sys.stdin.read()}))')
  curl --fail --silent --show-error --connect-timeout 5 --max-time 10 \
    -H "Content-Type: application/json" -d "$payload" "$WEBHOOK_URL" >/dev/null \
    || log "Falha ao enviar alerta"
}

check() {
  local result code elapsed
  if ! result=$(curl --silent --show-error --output /dev/null \
      --connect-timeout "$CONNECT_TIMEOUT" --max-time "$MAX_TIME" \
      --write-out '%{http_code} %{time_total}' "$SITE_URL"); then
    return 1
  fi
  read -r code elapsed <<< "$result"
  [[ "$code" == "200" ]] || return 1
  awk -v elapsed="$elapsed" -v limit="$MAX_RESPONSE_TIME" \
    'BEGIN { exit !(elapsed <= limit) }'
}

if check; then
  log "Healthcheck OK: $SITE_URL"
  exit 0
fi

log "Healthcheck falhou: $SITE_URL"
notify "🚨 $SITE_URL indisponível ou lento. Reiniciando $SERVICE_NAME."
if ! systemctl restart "$SERVICE_NAME"; then
  log "Falha ao reiniciar $SERVICE_NAME"
  notify "❌ Falha ao reiniciar $SERVICE_NAME em $SITE_URL."
  exit 1
fi
sleep 5
if check; then
  log "Serviço recuperado: $SERVICE_NAME"
  notify "✅ $SERVICE_NAME recuperado em $SITE_URL."
else
  log "Healthcheck ainda falha após reinício: $SITE_URL"
  notify "❌ $SITE_URL continua indisponível após reinício de $SERVICE_NAME."
  exit 1
fi
