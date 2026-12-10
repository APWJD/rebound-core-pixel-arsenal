#!/bin/zsh
set -euo pipefail

GAME_DIR="${0:A:h}"
WEB_DIR="$GAME_DIR/build/web"
ZIP_OUT="$GAME_DIR/rebound_core_itch.zip"

echo "=================================================="
echo "  REBOUND CORE — GODOT HTML5 & ITCH.IO EXPORTER   "
echo "=================================================="

find_godot_binary() {
  if [[ -f "$GAME_DIR/.godot/editor/project_metadata.cfg" ]]; then
    local meta_bin
    meta_bin="$(sed -n 's/^executable_path="\(.*\)"$/\1/p' "$GAME_DIR/.godot/editor/project_metadata.cfg" | head -n 1)"
    if [[ -n "$meta_bin" && -x "$meta_bin" ]]; then
      echo "$meta_bin"
      return 0
    fi
  fi

  local exact_candidates=(
    "/Applications/Godot.app/Contents/MacOS/Godot"
    "/Applications/Godot_mono.app/Contents/MacOS/Godot"
    "$HOME/Applications/Godot.app/Contents/MacOS/Godot"
    "$HOME/Downloads/Godot.app/Contents/MacOS/Godot"
    "/opt/homebrew/bin/godot"
    "/usr/local/bin/godot"
  )
  for candidate in "${exact_candidates[@]}"; do
    if [[ -x "$candidate" ]]; then
      echo "$candidate"
      return 0
    fi
  done

  if command -v mdfind >/dev/null 2>&1; then
    local spotlight_app
    spotlight_app="$(mdfind "kMDItemCFBundleIdentifier == 'org.godotengine.godot'" 2>/dev/null | head -n 1 || true)"
    if [[ -n "$spotlight_app" && -x "$spotlight_app/Contents/MacOS/Godot" ]]; then
      echo "$spotlight_app/Contents/MacOS/Godot"
      return 0
    fi
  fi

  if command -v godot >/dev/null 2>&1; then
    command -v godot
    return 0
  fi

  return 1
}

GODOT_BIN=""
if ! GODOT_BIN="$(find_godot_binary)"; then
  echo "[ERROR] Could not locate Godot 4 binary."
  exit 1
fi

mkdir -p "$GAME_DIR/build"
touch "$GAME_DIR/build/.gdignore"
mkdir -p "$WEB_DIR"

echo "[1/2] Exporting Godot 4 Web build to $WEB_DIR/index.html ..."
"$GODOT_BIN" --headless --path "$GAME_DIR" --export-release "Web (itch.io)" "$WEB_DIR/index.html"

echo "[2/2] Packaging itch.io bundle -> $ZIP_OUT ..."
rm -f "$ZIP_OUT"
(cd "$WEB_DIR" && zip -q -9 "$ZIP_OUT" index.html index.js index.wasm index.pck index.png index.icon.png index.apple-touch-icon.png index.audio.worklet.js index.audio.position.worklet.js)

echo "[DONE] Ready! Upload $ZIP_OUT to itch.io (Kind: HTML, Viewport: 1280 x 720)."
