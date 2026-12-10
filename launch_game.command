#!/bin/zsh
set -euo pipefail

GAME_DIR="${0:A:h}"
if [[ ! -f "$GAME_DIR/project.godot" && -f "$HOME/Documents/Game/project.godot" ]]; then
  GAME_DIR="$HOME/Documents/Game"
elif [[ ! -f "$GAME_DIR/project.godot" && -f "$HOME/Desktop/Game/project.godot" ]]; then
  GAME_DIR="$HOME/Desktop/Game"
fi

echo "=================================================="
echo "  REBOUND CORE: PIXEL EDITION — INSTANT LAUNCHER  "
echo "=================================================="

if [[ ! -f "$GAME_DIR/project.godot" ]]; then
  echo "[ERROR] Game project not found at: $GAME_DIR"
  exit 1
fi

# Close any previous playable game window (leaving Godot Editor untouched if open) so changes apply immediately
if pgrep -f "MacOS/Godot --path $GAME_DIR" >/dev/null 2>&1; then
  echo "[INFO] Reloading running game window with latest changes..."
  pkill -f "MacOS/Godot --path $GAME_DIR" 2>/dev/null || true
  sleep 0.35
elif pgrep -f "godot --path $GAME_DIR" >/dev/null 2>&1; then
  echo "[INFO] Reloading running game window with latest changes..."
  pkill -f "godot --path $GAME_DIR" 2>/dev/null || true
  sleep 0.35
fi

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
    "$HOME/Applications/Godot_mono.app/Contents/MacOS/Godot"
    "/opt/homebrew/bin/godot"
    "/usr/local/bin/godot"
  )

  for candidate in "${exact_candidates[@]}"; do
    if [[ -x "$candidate" ]]; then
      echo "$candidate"
      return 0
    fi
  done

  # Check wildcard Godot*.app bundles across Applications, Desktop, and Downloads
  setopt NULL_GLOB
  local app_bundles=(
    /Applications/*Godot*.app/Contents/MacOS/Godot
    "$HOME"/Applications/*Godot*.app/Contents/MacOS/Godot
    "$HOME"/Desktop/*Godot*.app/Contents/MacOS/Godot
    "$HOME"/Downloads/*Godot*.app/Contents/MacOS/Godot
    /private/var/folders/*/*/T/AppTranslocation/*/d/*Godot*.app/Contents/MacOS/Godot
  )
  unsetopt NULL_GLOB

  for bundle_bin in "${app_bundles[@]}"; do
    if [[ -x "$bundle_bin" ]]; then
      echo "$bundle_bin"
      return 0
    fi
  done

  # Query macOS Spotlight for any installed Godot.app anywhere on disk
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

  if command -v godot4 >/dev/null 2>&1; then
    command -v godot4
    return 0
  fi

  return 1
}

GODOT_BIN=""
if GODOT_BIN="$(find_godot_binary)"; then
  :
else
  echo "[INFO] Godot 4 was not found on this Mac yet."
  if [[ -x "/opt/homebrew/bin/brew" ]]; then
    echo "[INFO] Installing Godot 4 automatically via Homebrew..."
    /opt/homebrew/bin/brew install --cask godot
    xattr -dr com.apple.quarantine "/Applications/Godot.app" 2>/dev/null || true
  elif [[ -x "/usr/local/bin/brew" ]]; then
    echo "[INFO] Installing Godot 4 automatically via Homebrew..."
    /usr/local/bin/brew install --cask godot
    xattr -dr com.apple.quarantine "/Applications/Godot.app" 2>/dev/null || true
  else
    echo "[ERROR] Please install Godot 4 from https://godotengine.org/download/macos/"
    open "https://godotengine.org/download/macos/" 2>/dev/null || true
    exit 1
  fi

  if ! GODOT_BIN="$(find_godot_binary)"; then
    echo "[ERROR] Could not locate Godot binary after installation."
    exit 1
  fi
fi

echo "[OK] Using Godot binary: $GODOT_BIN"
echo "[OK] Launching latest build from: $GAME_DIR"

if [[ "${1:-}" == "--editor" || "${1:-}" == "-e" ]]; then
  nohup "$GODOT_BIN" --editor --path "$GAME_DIR" >/dev/null 2>&1 &
else
  nohup "$GODOT_BIN" --path "$GAME_DIR" >/dev/null 2>&1 &
fi

disown 2>/dev/null || true
echo "[READY] Rebound Core launched! Double-click this command anytime after changes to reload."
sleep 0.5
exit 0
