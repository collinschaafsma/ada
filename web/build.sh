#!/bin/sh
# Build the pure-Blood Ada PWA (zero Node/npm/TypeScript) into web/dist/
# and optionally install into ~/.local/share/ada/web/.
set -eu

BLOOD_WEB_REPO="${BLOOD_WEB_REPO:-https://github.com/anomalyco/blood-web.git}"
BLOOD_BIN="${BLOOD_BIN:-$HOME/.blood/bin/blood}"
cd "$(dirname "$0")"

if [ ! -d .blood-web/pkg/web ]; then
  rm -rf .blood-web
  git clone --depth 1 "$BLOOD_WEB_REPO" .blood-web
fi

"$BLOOD_BIN" pkg lock
"$BLOOD_BIN" check --all-errors
"$BLOOD_BIN" test --engine native app/app_tests.blood

mkdir -p target dist/assets
"$BLOOD_BIN" build ada_web.bw_call -o dist/assets/ada-app.wasm --emit cdylib --target wasm32-unknown-unknown --opt z

cp .blood-web/js/blood-boot.min.js dist/assets/blood-boot.min.js
cp .blood-web/js/blood-net.min.js dist/assets/blood-net.min.js
cp .blood-web/js/blood-host.min.js dist/assets/blood-host.min.js
cp .blood-web/js/blood-motion.min.js dist/assets/blood-motion.min.js
cp static/styles.css dist/assets/styles.css
cp static/index.html dist/index.html
cp static/manifest.json dist/manifest.json
cp static/sw.js dist/sw.js
cp static/icon.svg dist/icon.svg

if [ "${INSTALL_LOCAL:-1}" = "1" ]; then
  mkdir -p "$HOME/.local/share/ada/web/assets"
  cp -r dist/* "$HOME/.local/share/ada/web/"
fi

echo "Built Ada PWA -> $(pwd)/dist ($(du -h dist/assets/ada-app.wasm | cut -f1) wasm)"
