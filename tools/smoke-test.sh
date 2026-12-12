#!/usr/bin/env bash
# End-to-end runner & smoke test for MAPC 2016:
#   ./tools/smoke-test.sh            -> headless automated smoke test (~45s)
#   ./tools/smoke-test.sh --monitor  -> opens 2016 Java GraphMonitor (with red 'Encerrar e Limpar' button)
#   ./tools/smoke-test.sh --web      -> opens live browser map (with red 'Encerrar e Limpar Tudo' button)
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

KEEP=false
MODE="headless"
CONTINUOUS=false
SIM_WAIT=""
WEB_PORT=8765
ENCODING="${MAPC_ENCODING:-UTF-8}"

for arg in "$@"; do
  case "$arg" in
    --keep) KEEP=true ;;
    --continuous) CONTINUOUS=true ;;
    --monitor) MODE="monitor" ;;
    --web) MODE="web" ;;
    --port=*) WEB_PORT="${arg#*=}" ;;
    --wait=*) SIM_WAIT="${arg#*=}" ;;
  esac
done

if [ "$CONTINUOUS" = true ]; then
  SERVER_CONF="conf/team-g1-completescenario/2016-continuous-3sims.xml"
  JCM_FILE="conf/team-g1/continuous.jcm"
else
  SERVER_CONF="conf/team-g1-completescenario/2016-complete-3sims.xml"
  JCM_FILE="scenario1.jcm"
fi

# Ensure no stale instance is holding ports 12300/1099/WEB_PORT from a previous run
bash "$ROOT/tools/clean.sh" >/dev/null 2>&1 || true

WORK="$(mktemp -d)"
BIN_DIR="$WORK/bin"
ORIG_HOME="${HOME:-/tmp}"
mkdir -p "$BIN_DIR" "$WORK/home/.jacamo"
CLEANED=false

cleanup() {
  if [ "$CLEANED" = true ]; then
    return
  fi
  CLEANED=true
  echo ""
  echo "Encerrando processos e limpando arquivos temporários..."
  exec 3>&- 2>/dev/null || true
  kill "${FEEDER_PID:-}" "${MP:-}" "${WP:-}" "${AP:-}" "${BP:-}" "${SP:-}" 2>/dev/null || true
  PAT='^([^ ]*/)?(java .*(massim\.server\.Server|JaCaMoLauncher|massim\.javaagents\.App|GraphMonitor|util\.StartMonitor)|python3 .*web-monitor\.py)'
  pkill -f "$PAT" 2>/dev/null || true
  sleep 0.5
  kill -9 "${FEEDER_PID:-}" "${MP:-}" "${WP:-}" "${AP:-}" "${BP:-}" "${SP:-}" 2>/dev/null || true
  pkill -9 -f "$PAT" 2>/dev/null || true
  sleep 0.2
  if [ "$KEEP" = false ]; then
    rm -rf "$ROOT"/graphs "$ROOT"/xmls "$ROOT"/backup "$ROOT"/cache "$ROOT"/*.raw
    find "$ROOT/log" -mindepth 1 ! -name '.gitkeep' -exec rm -rf {} + 2>/dev/null || true
    rm -rf "$WORK"
    echo "Limpeza concluída (nenhum arquivo de execução deixado no projeto)."
  else
    echo "Logs mantidos em: $WORK e $ROOT/log"
  fi
}
trap cleanup EXIT
trap 'cleanup; exit 0' INT TERM HUP

echo "[1/4] Compilando fontes Java ($ENCODING)..."
find src -name '*.java' -print0 | xargs -0 javac -nowarn -encoding "$ENCODING" -cp 'lib/*' -d "$BIN_DIR"

CP=".:$BIN_DIR:lib/*"

echo "[2/4] Subindo servidor MASSim ($SERVER_CONF)..."
mkfifo "$WORK/srv.in"
exec 3<>"$WORK/srv.in"
HOME="$WORK/home" java -cp "$CP" massim.server.Server --conf "$SERVER_CONF" <"$WORK/srv.in" >"$WORK/server.log" 2>&1 &
SP=$!
(
  for _ in $(seq 1 45); do
    if [ "$(grep -c 'got authentication:' "$WORK/server.log" 2>/dev/null || true)" -ge 32 ]; then
      sleep 1
      break
    fi
    sleep 1
  done
  echo "" >&3 2>/dev/null || true
) &
FEEDER_PID=$!

for _ in $(seq 1 30); do
  if grep -q "Please press ENTER" "$WORK/server.log" 2>/dev/null; then
    break
  fi
  sleep 1
done

echo "[3/4] Subindo Time A ($JCM_FILE) e Time B (Java) em segundo plano..."
HOME="$WORK/home" xvfb-run -a java -cp "$CP" jacamo.infra.JaCaMoLauncher "$JCM_FILE" > "$WORK/teamA.log" 2>&1 &
AP=$!
HOME="$WORK/home" xvfb-run -a java -cp "$CP" massim.javaagents.App ./conf/team-g1/javaagentsconfig.xml > "$WORK/teamB.log" 2>&1 &
BP=$!

if [ "$MODE" = "monitor" ]; then
  echo "[4/4] Abrindo Monitor Gráfico de 2016 (clique no botão vermelho 'Encerrar e Limpar' na janela para sair)..."
  HOME="$ORIG_HOME" java -cp "$CP" util.StartMonitor -rmihost localhost -rmiport 1099 > "$WORK/monitor.log" 2>&1 &
  MP=$!
  wait "$MP" || true
elif [ "$MODE" = "web" ]; then
  URL="http://127.0.0.1:${WEB_PORT}"
  echo "[4/4] Abrindo Monitor Web ao vivo em: $URL"
  echo "      (Clique no botão vermelho '⏹ Encerrar e Limpar Tudo' na página para finalizar!)"
  python3 "$ROOT/tools/web-monitor.py" "$WEB_PORT" "$ROOT/xmls" &
  WP=$!
  sleep 1
  if command -v xdg-open >/dev/null 2>&1 && [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]; then
    HOME="$ORIG_HOME" xdg-open "$URL" >/dev/null 2>&1 || true
  fi
  if [ -n "$SIM_WAIT" ]; then
    sleep "$SIM_WAIT"
  else
    wait "$WP" || true
  fi
else
  WAIT_SECS="${SIM_WAIT:-40}"
  echo "[4/4] Rodando partida automática por ${WAIT_SECS}s..."
  sleep "$WAIT_SECS"
fi

AUTH_COUNT=$(grep -c "got authentication:" "$WORK/server.log" || true)
LAST_STEP=$(grep -oE "Simulation at step: [0-9]+" "$WORK/server.log" | tail -1 | awk '{print $4}' || echo "0")
ROLES_COUNT=$(grep -c "Got role:" "$ROOT/log/mas-0.log" 2>/dev/null || true)
ROLES_COUNT="${ROLES_COUNT:-0}"
CONF_ERRORS=$(grep -c "Error in config" "$WORK/server.log" || true)
DELIVERIES=$(grep -c "ENTREGA REALIZADA COM SUCESSO" "$ROOT/log/mas-0.log" 2>/dev/null || true)
DELIVERIES="${DELIVERIES:-0}"

echo "--- Resultado ---"
echo "Agentes autenticados: $AUTH_COUNT/32"
echo "Papéis recebidos no JaCaMo: $ROLES_COUNT/16"
echo "Último passo alcançado: ${LAST_STEP:-0}"
if [ "$CONTINUOUS" = true ]; then
  echo "Entregas realizadas (modo contínuo): $DELIVERIES"
fi
echo "Avisos 'Error in config.': $CONF_ERRORS"

if [ "$MODE" = "headless" ]; then
  if [ "$AUTH_COUNT" -lt 32 ] || [ "${LAST_STEP:-0}" -lt 10 ] || [ "$ROLES_COUNT" -lt 16 ] || [ "$CONF_ERRORS" -gt 0 ]; then
    echo "FALHA no smoke test!" >&2
    exit 1
  fi
  echo "SMOKE TEST OK!"
fi
