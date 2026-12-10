#!/bin/zsh
set -euo pipefail

export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

GAME_DIR="${0:A:h}"
if [[ ! -f "$GAME_DIR/project.godot" && -f "$HOME/Documents/Game/project.godot" ]]; then
  GAME_DIR="$HOME/Documents/Game"
fi

echo "=========================================================="
echo "  REBOUND CORE — DESKTOP RELEASE BUILDER (macOS & WIN)   "
echo "=========================================================="

if [[ ! -f "$GAME_DIR/project.godot" ]]; then
  echo "[ERROR] Game project not found at: $GAME_DIR"
  exit 1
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
if ! GODOT_BIN="$(find_godot_binary)"; then
  echo "[ERROR] Could not locate Godot 4 binary."
  echo "        Install Godot 4 into /Applications/Godot.app or open the project once in Godot Editor."
  exit 1
fi
echo "[OK] Using Godot: $GODOT_BIN"

raw_ver="$("$GODOT_BIN" --version | head -n 1 | tr -d '\r\n')"
ver_dir="${raw_ver%%.official*}"
ver_dir="${ver_dir%%.custom_build*}"
TEMPLATE_DIR="$HOME/Library/Application Support/Godot/export_templates/$ver_dir"
echo "[OK] Detected template directory: $TEMPLATE_DIR"

TMP_WORK="$(mktemp -d)"
cleanup() {
  rm -rf "$TMP_WORK"
}
trap cleanup EXIT

install_export_templates() {
  local tag="${ver_dir%.*}-${ver_dir##*.}"
  local tpz_file="$TMP_WORK/Godot_v${tag}_export_templates.tpz"
  local unpack_dir="$TMP_WORK/unpack"
  local urls=(
    "https://github.com/godotengine/godot-builds/releases/download/${tag}/Godot_v${tag}_export_templates.tpz"
    "https://github.com/godotengine/godot/releases/download/${tag}/Godot_v${tag}_export_templates.tpz"
  )

  echo "[INFO] Desktop export templates missing in $TEMPLATE_DIR."
  echo "[INFO] Downloading official Godot ${tag} export templates..."

  local downloaded=0
  for url in "${urls[@]}"; do
    echo "       Trying: $url"
    if curl -fL --retry 2 --progress-bar "$url" -o "$tpz_file"; then
      downloaded=1
      break
    fi
  done

  if [[ "$downloaded" -ne 1 || ! -s "$tpz_file" ]]; then
    local fallback_url=""
    fallback_url="$(python3 - "$ver_dir" <<'PY' 2>/dev/null || true
import json, sys, urllib.request
ver_dir = sys.argv[1]
parts = ver_dir.split(".")
prefixes = []
if len(parts) >= 2:
    prefixes.append(f"{parts[0]}.{parts[1]}-")
    prefixes.append(f"{parts[0]}.{parts[1]}.")
if parts:
    prefixes.append(f"{parts[0]}.")
for api in [
    "https://api.github.com/repos/godotengine/godot-builds/releases?per_page=30",
    "https://api.github.com/repos/godotengine/godot/releases?per_page=20",
]:
    try:
        req = urllib.request.Request(api, headers={"User-Agent": "rebound-core-release"})
        with urllib.request.urlopen(req, timeout=20) as resp:
            releases = json.loads(resp.read().decode("utf-8"))
        for pref in prefixes:
            for rel in releases:
                t = rel.get("tag_name", "")
                if not t.startswith(pref):
                    continue
                for asset in rel.get("assets", []):
                    if asset.get("name", "") == f"Godot_v{t}_export_templates.tpz":
                        print(asset.get("browser_download_url", ""))
                        sys.exit(0)
    except Exception:
        pass
PY
)"
    if [[ -n "$fallback_url" ]]; then
      echo "       Trying API match: $fallback_url"
      if curl -fL --retry 2 --progress-bar "$fallback_url" -o "$tpz_file"; then
        downloaded=1
      fi
    fi
  fi

  if [[ "$downloaded" -ne 1 || ! -s "$tpz_file" ]]; then
    echo "[ERROR] Automatic download of Godot ${tag} export templates failed."
    echo "        Open Godot -> Editor -> Manage Export Templates -> Download and Install,"
    echo "        then re-run this script."
    return 1
  fi

  mkdir -p "$unpack_dir" "$TEMPLATE_DIR"
  unzip -q -o "$tpz_file" -d "$unpack_dir"
  if [[ -d "$unpack_dir/templates" ]]; then
    cp -Rf "$unpack_dir/templates/"* "$TEMPLATE_DIR/"
  else
    cp -Rf "$unpack_dir/"* "$TEMPLATE_DIR/"
  fi
  echo "[OK] Export templates installed into: $TEMPLATE_DIR"
}

if [[ ! -f "$TEMPLATE_DIR/macos.zip" || ! -f "$TEMPLATE_DIR/windows_release_x86_64.exe" ]]; then
  install_export_templates
fi

if [[ ! -f "$TEMPLATE_DIR/macos.zip" || ! -f "$TEMPLATE_DIR/windows_release_x86_64.exe" ]]; then
  echo "[ERROR] Required templates (macos.zip, windows_release_x86_64.exe) still missing in:"
  echo "        $TEMPLATE_DIR"
  exit 1
fi

RELEASES_DIR="$GAME_DIR/releases"
MAC_DIR="$RELEASES_DIR/macos"
WIN_DIR="$RELEASES_DIR/windows"
MAC_APP="$MAC_DIR/Rebound Core.app"
MAC_DMG="$RELEASES_DIR/ReboundCore-macOS.dmg"
WIN_EXE="$WIN_DIR/ReboundCore.exe"
WIN_ZIP="$RELEASES_DIR/ReboundCore-Windows.zip"

mkdir -p "$MAC_DIR" "$WIN_DIR"
touch "$RELEASES_DIR/.gdignore"

echo ""
echo "[1/2] Exporting macOS Universal (.app + .dmg)..."
rm -rf "$MAC_APP" "$MAC_DMG"

if "$GODOT_BIN" --headless --path "$GAME_DIR" --export-release "macOS (DMG)" "$MAC_APP"; then
  if [[ -d "$MAC_APP" ]]; then
    xattr -cr "$MAC_APP" 2>/dev/null || true
    codesign --force --deep --sign - "$MAC_APP"
    DMG_STAGE="$TMP_WORK/dmg_stage"
    mkdir -p "$DMG_STAGE"
    cp -R "$MAC_APP" "$DMG_STAGE/"
    ln -s /Applications "$DMG_STAGE/Applications"
    if ! hdiutil create -volname "Rebound Core" -srcfolder "$DMG_STAGE" -ov -format UDZO "$MAC_DMG"; then
      echo "[WARN] Custom DMG staging failed; falling back to Godot's built-in DMG packager..."
      rm -f "$MAC_DMG"
      "$GODOT_BIN" --headless --path "$GAME_DIR" --export-release "macOS (DMG)" "$MAC_DMG"
    fi
  fi
fi

if [[ ! -s "$MAC_DMG" ]]; then
  echo "[WARN] Retrying direct Godot DMG export..."
  "$GODOT_BIN" --headless --path "$GAME_DIR" --export-release "macOS (DMG)" "$MAC_DMG"
fi

if [[ ! -s "$MAC_DMG" ]]; then
  echo "[ERROR] macOS DMG export failed: $MAC_DMG was not created."
  exit 1
fi

echo ""
echo "[2/2] Exporting Windows 64-bit Standalone (.exe + .zip)..."
rm -rf "$WIN_DIR"/* "$WIN_ZIP"
mkdir -p "$WIN_DIR"

"$GODOT_BIN" --headless --path "$GAME_DIR" --export-release "Windows Desktop (EXE)" "$WIN_EXE"
rm -f "$WIN_DIR/ReboundCore.console.exe"

if [[ ! -s "$WIN_EXE" ]]; then
  echo "[ERROR] Windows EXE export failed: $WIN_EXE was not created."
  exit 1
fi

(cd "$WIN_DIR" && zip -q -9 "$WIN_ZIP" ./*)

echo ""
echo "=========================================================="
echo "  DONE! DESKTOP RELEASE BUILDS READY IN ./releases/       "
echo "=========================================================="
du -h "$MAC_DMG"
if [[ -d "$MAC_APP" ]]; then
  du -sh "$MAC_APP"
fi
du -h "$WIN_EXE" "$WIN_ZIP"
echo ""
echo "Play on macOS:   Open $MAC_DMG (drag to Applications) or $MAC_APP"
echo "Play on Windows: Run  $WIN_EXE (or share $WIN_ZIP)"
echo ""
echo "Optional GitHub Release upload command:"
echo "  gh release create v1.2.0 \"$MAC_DMG\" \"$WIN_ZIP\" \"$WIN_EXE\" --title \"Rebound Core v1.2.0\" --notes \"macOS Universal DMG & Windows 64-bit EXE builds\""
