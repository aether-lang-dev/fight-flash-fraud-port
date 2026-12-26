#!/bin/sh
set -eu

ROOT="$(cd "$(dirname "$0")/.." && pwd)"

# Resolve the aether-ui checkout. $AETHER_UI_DIR wins; otherwise probe the
# layouts that actually occur — a sibling of this repo, a flat ~/scm, or
# the ~/scm/AetherThings grouping — and take the first that is really
# there. Hardcoding one guess silently compiled against a nonexistent tree
# and failed later with a confusing "Undefined function 'ui.window'".
if [ -z "${AETHER_UI_DIR:-}" ]; then
    for _cand in "$(dirname "$ROOT")/aether-ui" "$HOME/scm/aether-ui" "$HOME/scm/AetherThings/aether-ui"; do
        if [ -f "$_cand/ui/module.ae" ]; then AETHER_UI_DIR="$_cand"; break; fi
    done
    AETHER_UI_DIR="${AETHER_UI_DIR:-$HOME/scm/aether-ui}"
fi
if [ ! -f "$AETHER_UI_DIR/ui/module.ae" ]; then
    echo "Error: aether-ui checkout not found at '$AETHER_UI_DIR' (no ui/module.ae)." >&2
    echo "       Run ./bootstrap.sh, or set AETHER_UI_DIR to your checkout." >&2
    exit 1
fi
# vg, which `ui` draws with, uses ae2d: aether-ui's submodule.
if [ ! -f "$AETHER_UI_DIR/deps/ae2d/ae2d/scene.ae" ]; then
    echo "Error: $AETHER_UI_DIR/deps/ae2d is empty; run: git -C $AETHER_UI_DIR submodule update --init" >&2
    exit 1
fi
AE="${AE:-ae}"
SOURCE="${1:-app/fight_flash_fraud.ae}"
OUTPUT="${2:-build/fight_flash_fraud}"

cd "$ROOT"
mkdir -p "$(dirname "$OUTPUT")"

# `import ui` brings aether-ui's native backend with it (aether-ui fa1223f9,
# Aether 0.1007.0): ui/module.ae names the backend sources, frameworks,
# pkg-config packages (gtk4 and epoxy; libnotify when found) and flags for
# each platform, so `ae build` with aether-ui (and its deps/ae2d submodule) on
# the module path is the whole build. The AetherUIDriver test server is in only when asked for:
# AETHER_UI_WITH_DRIVER=1 (scripts/test-ui.sh builds that way); `make app`
# builds the app without it.
DRIVER=""
if [ "${AETHER_UI_WITH_DRIVER:-0}" = "1" ]; then
    DRIVER="-DAETHER_UI_WITH_DRIVER"
fi

echo "Building $SOURCE -> $OUTPUT${DRIVER:+ (with the AetherUIDriver)}"
"$AE" build --lib "$AETHER_UI_DIR" --lib "$AETHER_UI_DIR/deps/ae2d" --lib "$ROOT/src" $DRIVER "$SOURCE" -o "$OUTPUT"
echo "Built: $OUTPUT"
