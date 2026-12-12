#!/usr/bin/env bash
# Runs a local MASSim match in an isolated directory.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
KEEP=false
MODE=headless
CONTINUOUS=false
SIM_WAIT=""
WEB_PORT=8765
ENCODING="${MAPC_ENCODING:-UTF-8}"

for arg in "$@"; do
  case "$arg" in
    --keep) KEEP=true ;;
    --continuous) CONTINUOUS=true ;;
    --monitor|--web)
      if [ "$MODE" != headless ]; then
        echo 'Escolha apenas um monitor.' >&2
        exit 2
      fi
      MODE="${arg#--}"
      ;;
    --port=*) WEB_PORT="${arg#*=}" ;;
    --wait=*) SIM_WAIT="${arg#*=}"
      if [[ ! "$SIM_WAIT" =~ ^[1-9][0-9]{0,6}$ ]]; then
        echo 'Use --wait com um número inteiro positivo de segundos.' >&2
        exit 2
      fi
      ;;
    *) echo "Opção desconhecida: $arg" >&2; exit 2 ;;
  esac
done

if [[ ! "$WEB_PORT" =~ ^[1-9][0-9]{0,4}$ ]] || (( WEB_PORT > 65535 )); then
  echo 'Use --port com um número entre 1 e 65535.' >&2
  exit 2
fi

required=(java javac xvfb-run xauth setsid)
if [ "$MODE" = web ]; then
  required+=(python3)
fi
for tool in "${required[@]}"; do
  if ! command -v "$tool" >/dev/null; then
    echo "Dependência ausente: $tool" >&2
    exit 1
  fi
done

ports=(12300 1099)
if [ "$MODE" = web ]; then
  if [ "$WEB_PORT" = 12300 ] || [ "$WEB_PORT" = 1099 ]; then
    echo 'A porta do monitor web deve ser diferente das portas do MASSim.' >&2
    exit 2
  fi
  ports+=("$WEB_PORT")
fi
for port in "${ports[@]}"; do
  if ( : </dev/tcp/127.0.0.1/"$port" ) 2>/dev/null; then
    echo "A porta $port está ocupada. Encerre a execução anterior antes de iniciar outra." >&2
    exit 1
  fi
done

if [ "$CONTINUOUS" = true ]; then
  SERVER_CONF=conf/team-g1-completescenario/2016-continuous-3sims.xml
  JCM_FILE=conf/team-g1/continuous.jcm
else
  SERVER_CONF=conf/team-g1-completescenario/2016-complete-3sims.xml
  JCM_FILE=scenario1.jcm
fi

WORK="$(mktemp -d)"
PIDS=()
cleanup() {
  exec 3>&-
  for pid in "${PIDS[@]}"; do
    kill -TERM -- "-$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null || true
  done
  if [ "${#PIDS[@]}" -gt 0 ]; then
    sleep 0.5
  fi
  for pid in "${PIDS[@]}"; do
    kill -KILL -- "-$pid" 2>/dev/null || true
    wait "$pid" 2>/dev/null || true
  done
  if [ "$KEEP" = true ]; then
    echo "Arquivos da execução mantidos em: $WORK"
  else
    rm -rf -- "$WORK"
    echo 'Arquivos temporários desta execução removidos.'
  fi
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
trap 'exit 129' HUP

fail() {
  echo "FALHA no smoke test: $*" >&2
  for log in "$WORK"/*.log "$WORK"/log/mas-0.log; do
    if [ -f "$log" ]; then
      printf '\n%s\n' "--- $(basename "$log") ---" >&2
      tail -n 20 "$log" >&2
    fi
  done
  exit 1
}

count_matches() {
  if [ -f "$2" ]; then
    grep -c -- "$1" "$2" || true
  else
    echo 0
  fi
}

all_running() {
  for pid in "$@"; do
    kill -0 "$pid" 2>/dev/null || return 1
  done
}

monotonic_seconds() {
  local uptime
  read -r uptime _ </proc/uptime
  printf '%s\n' "${uptime%%.*}"
}

auth_count() {
  awk -F 'username=| password=' '/got authentication:/ && $2 ~ /^[ab]([1-9]|1[0-6])$/ { seen[$2]=1 } END { print length(seen) }' server.log
}

jason_events() {
  { grep -h -- "$1" log/mas-*.log 2>/dev/null || true; } | wc -l
}

mkdir -p "$WORK/bin" "$WORK/home/.jacamo" "$WORK/log"
for path in conf lib osm src eismassimconfig.xml logging.properties scenario1.jcm; do
  ln -s "$ROOT/$path" "$WORK/$path"
done
cd "$WORK"

echo "[1/4] Compilando fontes Java ($ENCODING)..."
find "$ROOT/src" -name '*.java' -print0 | xargs -0 javac --release 21 -encoding "$ENCODING" -cp 'lib/*' -d bin
CP=".:bin:lib/*"
JAVA=(java "-Duser.home=$WORK/home" -cp "$CP")

echo "[2/4] Subindo servidor MASSim ($SERVER_CONF)..."
mkfifo server.in
exec 3<>server.in
setsid "${JAVA[@]}" massim.server.Server --conf "$SERVER_CONF" <server.in 3>&- >server.log 2>&1 &
SP=$!
PIDS+=("$SP")

deadline=$(( $(monotonic_seconds) + 30 ))
until grep -q 'Please press ENTER' server.log; do
  all_running "$SP" && (( $(monotonic_seconds) < deadline )) || fail 'o servidor não ficou pronto.'
  sleep 0.2
done

echo "[3/4] Subindo Time A ($JCM_FILE) e Time B (Java)..."
setsid xvfb-run -a -e "$WORK/teamA-xvfb.log" "${JAVA[@]}" jacamo.infra.JaCaMoLauncher "$JCM_FILE" 3>&- >teamA.log 2>&1 &
AP=$!
setsid xvfb-run -a -n 110 -e "$WORK/teamB-xvfb.log" "${JAVA[@]}" massim.javaagents.App ./conf/team-g1/javaagentsconfig.xml 3>&- >teamB.log 2>&1 &
BP=$!
PIDS+=("$AP" "$BP")

deadline=$(( $(monotonic_seconds) + 60 ))
until (( $(auth_count) == 32 )); do
  all_running "$SP" "$AP" "$BP" && (( $(monotonic_seconds) < deadline )) || fail 'faltaram agentes autenticados.'
  sleep 0.2
done
printf '\n' >&3

deadline=$(( $(monotonic_seconds) + 60 ))
until grep -q 'Simulation at step:' server.log; do
  all_running "$SP" "$AP" "$BP" && (( $(monotonic_seconds) < deadline )) || fail 'a simulação não começou.'
  sleep 0.2
done

if [ "$MODE" = monitor ]; then
  echo '[4/4] Abrindo monitor desktop...'
  setsid "${JAVA[@]}" util.StartMonitor --cleanup-on-exit 3>&- >monitor.log 2>&1 &
  MP=$!
  PIDS+=("$MP")
elif [ "$MODE" = web ]; then
  URL="http://127.0.0.1:${WEB_PORT}"
  echo "[4/4] Monitor web em $URL"
  setsid python3 "$ROOT/tools/web-monitor.py" "$WEB_PORT" "$WORK/xmls" --managed 3>&- >monitor.log 2>&1 &
  MP=$!
  PIDS+=("$MP")
  if command -v xdg-open >/dev/null 2>&1 && [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]; then
    xdg-open "$URL" 3>&- >/dev/null 2>&1 &
  fi
else
  SIM_WAIT="${SIM_WAIT:-40}"
  echo "[4/4] Rodando partida automática por ${SIM_WAIT}s..."
fi

deadline=$(( $(monotonic_seconds) + ${SIM_WAIT:-0} ))
expected_rounds=$(count_matches '^[[:space:]]*<simulation[[:space:]]' "$SERVER_CONF")
while [ -z "$SIM_WAIT" ] || (( $(monotonic_seconds) < deadline )); do
  if [ -n "${MP:-}" ] && ! kill -0 "$MP" 2>/dev/null; then
    wait "$MP" || fail 'o monitor terminou com erro.'
    break
  fi
  if (( $(count_matches 'Winner of' server.log) == expected_rounds )); then
    if [ "$MODE" = headless ]; then
      end_marker='END OF THE ROUND'
      if [ "$CONTINUOUS" = true ]; then
        end_marker='END OF SIMULATION ROUND'
      fi
      # The server can report its result before Jason consumes the last simEnd packet.
      end_deadline=$(( $(monotonic_seconds) + 5 ))
      while (( $(jason_events "$end_marker") < expected_rounds * 16 && $(monotonic_seconds) < end_deadline )); do
        sleep 0.2
      done
      break
    fi
  else
    all_running "$SP" "$AP" "$BP" || fail 'um processo da simulação terminou antes da verificação.'
  fi
  sleep 0.2
done

AUTH_COUNT=$(auth_count)
LAST_STEP=$(awk '/Simulation at step: / { step=$NF } END { print step+0 }' server.log)
ROLES_COUNT=$(jason_events 'Got role:')
CONF_ERRORS=$(count_matches 'Error in config' server.log)

echo '--- Resultado ---'
echo "Agentes autenticados: $AUTH_COUNT/32"
echo "Mensagens de papel de veículo no JaCaMo: $ROLES_COUNT"
echo "Último passo alcançado: $LAST_STEP"
if [ "$CONTINUOUS" = true ]; then
  echo "Ações de entrega com sucesso reportadas pelo Time A: $(jason_events 'ENTREGA REALIZADA COM SUCESSO')"
fi
echo "Avisos 'Error in config.': $CONF_ERRORS"

if [ "$MODE" = headless ]; then
  if (( AUTH_COUNT < 32 || LAST_STEP < 10 || ROLES_COUNT < 16 || CONF_ERRORS > 0 )); then
    fail 'critérios de validação não atingidos.'
  fi
  echo 'SMOKE TEST OK!'
fi
