#!/usr/bin/env bash
# install-keyring-shim.sh — make the app-bundled zcode.cjs runnable standalone.
#
# Resources/glm/zcode.cjs does import("@napi-rs/keyring"), but the native module
# only exists in app.asar.unpacked/node_modules — resolvable from Electron main,
# not from the CLI bundle. This shim puts a minimal package next to zcode.cjs so
# standalone `--prompt` runs can decrypt the shared credential store.
# Re-run after every ZCode.app update (the bundle is replaced).
set -euo pipefail

APP="${ZCODE_APP:-/Applications/ZCode.app}"
GLM="$APP/Contents/Resources/glm"
SHIM="$GLM/node_modules/@napi-rs/keyring"
SRC="$APP/Contents/Resources/app.asar.unpacked/node_modules/@napi-rs/keyring-darwin-arm64"

[ -d "$SRC" ] || { echo "native module not found: $SRC" >&2; exit 1; }
mkdir -p "$SHIM"
cp "$SRC"/keyring.*.node "$SHIM"/
printf '{"name":"@napi-rs/keyring","version":"1.0.0","main":"index.js"}' > "$SHIM/package.json"
printf 'module.exports = require("./keyring.darwin-arm64.node");\n' > "$SHIM/index.js"
echo "shim installed: $SHIM"
