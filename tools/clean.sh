#!/usr/bin/env bash
# Stops any lingering MAPC 2016 Java/Python processes and deletes all runtime-generated files.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

PAT='^([^ ]*/)?(java .*(massim\.server\.Server|JaCaMoLauncher|massim\.javaagents\.App|GraphMonitor|util\.StartMonitor)|python3 .*web-monitor\.py)'

pkill -f "$PAT" 2>/dev/null || true
sleep 0.4
pkill -9 -f "$PAT" 2>/dev/null || true
sleep 0.2

rm -rf "$ROOT"/bin "$ROOT"/build "$ROOT"/graphs "$ROOT"/xmls "$ROOT"/backup "$ROOT"/cache "$ROOT"/*.raw
find "$ROOT/log" -mindepth 1 ! -name '.gitkeep' -exec rm -rf {} + 2>/dev/null || true
echo "Tudo limpo em $ROOT."
