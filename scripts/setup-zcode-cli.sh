#!/usr/bin/env bash
# setup-zcode-cli.sh — build the ZCode CLI from source and install wrappers.
#
# Why: the app-bundled Resources/glm/zcode.cjs works standalone for headless
# prompts (after install-keyring-shim.sh) but lacks the TUI package; the source
# build is the full product and shares the same ~/.zcode credentials.
set -euo pipefail

SRC="${ZCODE_SRC:-$HOME/zcode-build}"
BIN_DIR="${ZCODE_BIN_DIR:-$HOME/.local/bin}"
SKILL_DIR="$(cd "$(dirname "$0")/.." && pwd)"

command -v mise >/dev/null || { echo "mise required (pins node 24.14 + pnpm 10.33)" >&2; exit 1; }

if [ ! -d "$SRC/.git" ]; then
  git clone --depth 1 https://github.com/zai-org/ZCode "$SRC"
fi
cd "$SRC"
eval "$(mise activate bash)"
mise install                      # node 24.14.0 + pnpm 10.33.2 per mise.toml
COREPACK_ENABLE_PROJECT_SPEC=0 pnpm install --frozen-lockfile
COREPACK_ENABLE_PROJECT_SPEC=0 pnpm --filter @zcode/cli... build
node apps/zcode-cli/packages/cli/dist/zcode.cjs --version

mkdir -p "$BIN_DIR"
install -m 755 "$SKILL_DIR/bin/zcode" "$BIN_DIR/zcode"
install -m 755 "$SKILL_DIR/zcredit" "$BIN_DIR/zcredit" 2>/dev/null || \
  ln -sf "$SKILL_DIR/zcredit" "$BIN_DIR/zcredit"
echo "installed: $BIN_DIR/zcode, $BIN_DIR/zcredit"
