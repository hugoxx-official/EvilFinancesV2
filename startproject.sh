#!/usr/bin/env bash
# ╔══════════════════════════════════════════════╗
# ║   EvilFinance — startproject.sh              ║
# ║   Levanta backend + Flutter web en localhost ║
# ╚══════════════════════════════════════════════╝

set -e

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKEND_DIR="$ROOT/backend"
BACKEND_PORT="${BACKEND_PORT:-8080}"
FLUTTER_PORT="${FLUTTER_PORT:-5000}"

# ─── Colores ───────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
CYAN='\033[0;36m'
YELLOW='\033[1;33m'
RESET='\033[0m'

log()  { echo -e "${CYAN}[EvilFinance]${RESET} $*"; }
ok()   { echo -e "${GREEN}[OK]${RESET} $*"; }
warn() { echo -e "${YELLOW}[WARN]${RESET} $*"; }
err()  { echo -e "${RED}[ERROR]${RESET} $*"; }

echo ""
echo -e "${CYAN}╔══════════════════════════════════════╗${RESET}"
echo -e "${CYAN}║   EvilFinance — startproject         ║${RESET}"
echo -e "${CYAN}╚══════════════════════════════════════╝${RESET}"
echo ""

# ─── Verificar dependencias ────────────────────
check_dep() {
  if ! command -v "$1" &>/dev/null; then
    err "Falta '$1'. Instálalo antes de continuar."
    exit 1
  fi
}

check_dep dart
check_dep flutter

# ─── Función para matar procesos al salir ──────
PIDS=()
cleanup() {
  echo ""
  log "Deteniendo servicios..."
  for pid in "${PIDS[@]}"; do
    kill "$pid" 2>/dev/null || true
  done
  ok "Servicios detenidos."
}
trap cleanup EXIT INT TERM

# ─── 1. Instalar dependencias del backend ──────
log "Instalando dependencias del backend..."
cd "$BACKEND_DIR"
dart pub get --quiet
ok "Backend: dependencias OK"

# ─── 2. Iniciar backend ────────────────────────
log "Iniciando backend en puerto $BACKEND_PORT..."
PORT=$BACKEND_PORT dart run bin/server.dart &
BACKEND_PID=$!
PIDS+=($BACKEND_PID)

# Esperar a que el backend responda
BACKEND_URL="http://127.0.0.1:$BACKEND_PORT"
for i in $(seq 1 15); do
  sleep 1
  if curl -s "$BACKEND_URL" &>/dev/null; then
    ok "Backend activo en $BACKEND_URL"
    break
  fi
  if [ $i -eq 15 ]; then
    err "Backend no respondió en 15 segundos"
    exit 1
  fi
done

# ─── 3. Verificar endpoint /api/sync ──────────
SYNC_STATUS=$(curl -s "$BACKEND_URL/api/sync" | head -c 100)
if echo "$SYNC_STATUS" | grep -q '"status"'; then
  ok "Endpoint /api/sync: OK"
else
  warn "Endpoint /api/sync no respondió como esperado"
fi

# ─── 4. Instalar dependencias Flutter ─────────
cd "$ROOT"
log "Instalando dependencias Flutter..."
flutter pub get --quiet
ok "Flutter: dependencias OK"

# ─── 5. Habilitar web si no está habilitado ────
flutter config --enable-web --quiet 2>/dev/null || true

# ─── 6. Iniciar Flutter Web ───────────────────
log "Iniciando Flutter Web en puerto $FLUTTER_PORT..."
flutter run -d web-server --web-port "$FLUTTER_PORT" --web-hostname 0.0.0.0 &
FLUTTER_PID=$!
PIDS+=($FLUTTER_PID)

echo ""
echo -e "${GREEN}╔══════════════════════════════════════════════════╗${RESET}"
echo -e "${GREEN}║   🔥 EvilFinance corriendo en localhost          ║${RESET}"
echo -e "${GREEN}║                                                  ║${RESET}"
echo -e "${GREEN}║   App Web:  http://localhost:$FLUTTER_PORT             ║${RESET}"
echo -e "${GREEN}║   Backend:  http://localhost:$BACKEND_PORT             ║${RESET}"
echo -e "${GREEN}║   API Sync: http://localhost:$BACKEND_PORT/api/sync    ║${RESET}"
echo -e "${GREEN}║                                                  ║${RESET}"
echo -e "${GREEN}║   Ctrl+C para detener todo                       ║${RESET}"
echo -e "${GREEN}╚══════════════════════════════════════════════════╝${RESET}"
echo ""

# ─── Esperar hasta Ctrl+C ─────────────────────
wait $FLUTTER_PID
