#!/bin/bash
# Build Lumo, pasang ke /Applications, lalu buka.
set -euo pipefail
cd "$(dirname "$0")/.."

scripts/build-app.sh
pkill -x Lumo && sleep 1 || true
rm -rf /Applications/Lumo.app
# Dipindah, bukan disalin, supaya cuma ada satu Lumo.app yang dikenal macOS.
mv build/Lumo.app /Applications/Lumo.app
open /Applications/Lumo.app
echo "Terpasang di /Applications/Lumo.app"
