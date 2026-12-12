#!/usr/bin/env bash
# Deletes runtime files from a manual run in this checkout.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

rm -rf "$ROOT"/bin "$ROOT"/build "$ROOT"/graphs "$ROOT"/xmls "$ROOT"/backup "$ROOT"/cache "$ROOT"/*.raw
if [ -d "$ROOT/log" ]; then
  find "$ROOT/log" -mindepth 1 -maxdepth 1 ! -name '.gitkeep' -exec rm -rf {} +
fi
echo "Tudo limpo em $ROOT."
