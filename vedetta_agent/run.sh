#!/usr/bin/env bashio
# shellcheck shell=bash
# Vedetta Agent per Home Assistant: scarica l'agent dal server Vedetta,
# genera la configurazione dalle opzioni dell'add-on e lo avvia.
set -euo pipefail

# Options: /data/options.json is written by the Supervisor for every add-on;
# bashio (Supervisor API) is only a fallback.
opt() {
  local v=""
  if [ -r /data/options.json ]; then
    v=$(jq -r --arg k "$1" 'if has($k) and .[$k] != null then .[$k] | tostring else empty end' /data/options.json 2>/dev/null || true)
  fi
  if [ -z "$v" ]; then
    v=$(bashio::config "$1" 2>/dev/null || true)
    [ "$v" = "null" ] && v=""
  fi
  printf '%s' "${v:-$2}"
}

SERVER_URL=$(opt server_url "")
SERVER_URL=${SERVER_URL%/}
TOKEN=$(opt token "")
INTERVAL=$(opt interval 30)
TERMINAL=$(opt terminal false)
INSECURE=$(opt insecure_tls false)
UPD_HOURS=$(opt updates_check_hours 6)
UPD_ALLOWED=$(opt updates_allowed false)
REBOOT=$(opt reboot_allowed false)
case "$UPD_HOURS" in ''|*[!0-9]*) UPD_HOURS=6 ;; esac

if [ -z "$SERVER_URL" ] || [ -z "$TOKEN" ]; then
  bashio::exit.nok "Impostare server_url e token nella configurazione dell'add-on (li fornisce Vedetta con 'Aggiungi server')."
fi

case "$(uname -m)" in
  x86_64) ARCH=amd64 ;;
  aarch64) ARCH=arm64 ;;
  armv7l|armv7*) ARCH=armv7 ;;
  *) bashio::exit.nok "Architettura non supportata: $(uname -m)" ;;
esac

BIN=/data/vedetta-agent
CURL=(curl -fsSL --retry 3 --connect-timeout 15)
if [ "$INSECURE" = "true" ]; then CURL+=(-k); fi

# --- download / update of the agent (kept if the server is unreachable) -------
NAME="vedetta-agent-linux-${ARCH}"
TMP=$(mktemp -d)
if "${CURL[@]}" -o "$TMP/$NAME" "$SERVER_URL/download/$NAME" && "${CURL[@]}" -o "$TMP/SHA256SUMS" "$SERVER_URL/download/SHA256SUMS"; then
  EXPECTED=$(grep " ${NAME}\$" "$TMP/SHA256SUMS" | awk '{print $1}')
  ACTUAL=$(sha256sum "$TMP/$NAME" | awk '{print $1}')
  if [ -n "$EXPECTED" ] && [ "$EXPECTED" = "$ACTUAL" ]; then
    chmod 0755 "$TMP/$NAME"
    mv -f "$TMP/$NAME" "$BIN"
    bashio::log.info "Agent $("$BIN" -version) scaricato da $SERVER_URL (checksum verificato)"
  else
    bashio::log.error "Checksum SHA256 non valido: l'agent scaricato viene scartato"
  fi
else
  bashio::log.warning "Impossibile scaricare l'agent da $SERVER_URL"
fi
rm -rf "$TMP"
[ -x "$BIN" ] || bashio::exit.nok "Agent non disponibile: verificare server_url e la raggiungibilità del server Vedetta"

# --- system information from the Supervisor ----------------------------------
HOST_NAME="" ; OS_NAME=""
if [ -n "${SUPERVISOR_TOKEN:-}" ] && bashio::supervisor.ping >/dev/null 2>&1; then
  HOST_NAME=$(bashio::host.hostname 2>/dev/null || true)
  OS=$(bashio::info.operating_system 2>/dev/null || true)
  CORE=$(bashio::core.version 2>/dev/null || true)
  OS_NAME="${OS:-Home Assistant}${CORE:+ · Core $CORE}"
else
  bashio::log.warning "Supervisor non raggiungibile: nome host e versione di Home Assistant non disponibili"
fi
[ -n "$OS_NAME" ] || OS_NAME="Home Assistant"

# --- configuration -----------------------------------------------------------
CONF=/data/agent.conf
umask 077
cat > "$CONF" <<CONFEOF
SERVER_URL=${SERVER_URL}
TOKEN=${TOKEN}
INTERVAL=${INTERVAL}
TERMINAL=$([ "$TERMINAL" = "true" ] && echo yes || echo no)
TERMINAL_USER=root
INSECURE_TLS=$([ "$INSECURE" = "true" ] && echo yes || echo no)
HOST_NAME=${HOST_NAME}
OS_NAME=${OS_NAME}
# inside an add-on the container's own users are meaningless; updates are the
# Home Assistant ones (Core, OS, Supervisor, add-ons), through the Supervisor
COLLECT_USERS=no
UPDATES_CHECK_HOURS=${UPD_HOURS}
UPDATES_UPGRADE=$([ "$UPD_ALLOWED" = "true" ] && echo yes || echo no)
REBOOT_ALLOWED=$([ "$REBOOT" = "true" ] && echo yes || echo no)
BLOCK_ALLOWED=no
DOCKER_SOCKET=/run/docker.sock
CONFEOF

if [ ! -S /run/docker.sock ]; then
  bashio::log.warning "Docker API non disponibile: disattivare la 'Modalità protezione' dell'add-on per vedere i container"
fi
bashio::log.info "Avvio Vedetta agent verso ${SERVER_URL} (host: ${HOST_NAME:-?}, sistema: ${OS_NAME})"
exec "$BIN" -config "$CONF"
