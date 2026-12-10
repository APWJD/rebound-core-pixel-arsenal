#!/bin/zsh
set -euo pipefail

export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

GAME_DIR="${0:A:h}"
if [[ ! -f "$GAME_DIR/project.godot" && -f "$HOME/Documents/Game/project.godot" ]]; then
  GAME_DIR="$HOME/Documents/Game"
fi

if [[ ! -f "$GAME_DIR/project.godot" ]]; then
  echo "[ERROR] Game project not found at: $GAME_DIR"
  exit 1
fi

cd "$GAME_DIR"

TAG="${1:-v1.2.0}"
REPO_URL="https://github.com/APWJD/rebound-core-pixel-arsenal"

echo "=========================================================="
echo "  REBOUND CORE — PUBLISH GITHUB RELEASE ($TAG)            "
echo "=========================================================="

# Ensure launcher and exporter scripts stay executable for Finder double-clicks
for script_name in \
  export_desktop_releases.command \
  export_web_itch.command \
  launch_game.command \
  play_web_export.command \
  publish_github_release.command
do
  if [[ -f "$GAME_DIR/$script_name" ]]; then
    chmod +x "$GAME_DIR/$script_name"
  fi
done

LOCAL_BUILD_OK=0
echo ""
echo "[1/4] Building macOS (.dmg / .app) and Windows (.exe / .zip)..."
if zsh "$GAME_DIR/export_desktop_releases.command"; then
  LOCAL_BUILD_OK=1
else
  echo "[WARN] Local desktop export did not finish cleanly; continuing with Web/Git push..."
fi

echo ""
echo "[2/4] Refreshing HTML5 / itch.io bundle..."
zsh "$GAME_DIR/export_web_itch.command" || echo "[WARN] Web export skipped/failed; continuing..."

echo ""
echo "[3/4] Committing and pushing latest project changes to GitHub (main)..."
git add -A
if ! git diff --cached --quiet; then
  git commit -m "Release ${TAG}: 12 campaign sectors, macOS DMG & Windows EXE release builds"
else
  echo "[OK] Working tree clean; no new source commit needed."
fi
git push origin main

echo ""
echo "[4/4] Publishing GitHub Release ${TAG}..."
if [[ "$LOCAL_BUILD_OK" -eq 1 ]] && command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
  ASSETS=(
    "$GAME_DIR/releases/ReboundCore-macOS.dmg"
    "$GAME_DIR/releases/ReboundCore-Windows.zip"
    "$GAME_DIR/releases/windows/ReboundCore.exe"
  )
  if [[ -f "$GAME_DIR/rebound_core_itch.zip" ]]; then
    ASSETS+=("$GAME_DIR/rebound_core_itch.zip")
  fi

  if gh release view "$TAG" >/dev/null 2>&1; then
    echo "[INFO] Release ${TAG} already exists; uploading updated assets..."
    gh release upload "$TAG" "${ASSETS[@]}" --clobber
  else
    NOTES_FILE="$(mktemp)"
    cat > "$NOTES_FILE" <<'EOF'
## Downloads

- **macOS (Apple Silicon + Intel Universal)**: Download `ReboundCore-macOS.dmg`, open it, and drag **Rebound Core.app** into **Applications**. *(Right-click -> Open on first launch if macOS asks about an unidentified developer.)*
- **Windows (64-bit Standalone)**: Download `ReboundCore.exe` (single portable executable) or `ReboundCore-Windows.zip`.
- **Browser / itch.io**: Upload `rebound_core_itch.zip` (`1280 x 720` HTML5 embed).

## Highlights in This Release

- **12 Campaign Sectors** (`01 // NEON LAB` through `12 // ASTRAL NEXUS`) with signature Raid Boss moves and hazard biomes (`acid`, `chrono`, `frost`, `lava`, `laser`, `gravity`, `void`)
- **Camera Follow & Smaller Viewport Zoom (`1.50x`)** + **Reduced View Shake** (`SHAKE_SCALE = 0.35`)
- **Performance & Audio Fixes** for dense ball/bullet waves
- **`0.90x` Paced Game Speed** + **Boss Self-Damage Immunity** and **Single-Bounce Player-Only Boss Bolts**
EOF
    gh release create "$TAG" "${ASSETS[@]}" \
      --target main \
      --title "Rebound Core: Pixel Arsenal ${TAG}" \
      --notes-file "$NOTES_FILE" \
      --latest
    rm -f "$NOTES_FILE"
  fi

  RELEASE_LINK="$(gh release view "$TAG" --json url -q .url 2>/dev/null || echo "${REPO_URL}/releases/tag/${TAG}")"
  echo ""
  echo "[DONE] GitHub Release published: $RELEASE_LINK"
  open "$RELEASE_LINK" >/dev/null 2>&1 || true
else
  echo "[INFO] gh CLI missing/unauthenticated or local export templates unavailable."
  echo "[INFO] Pushing tag ${TAG} so GitHub Actions builds macOS DMG, Windows EXE, and Web zip automatically..."
  git tag -f "$TAG"
  git push -f origin "$TAG"
  echo ""
  echo "[DONE] Tag ${TAG} pushed! Watch the cloud build here:"
  echo "       ${REPO_URL}/actions"
  echo "       Once complete, downloads appear here:"
  echo "       ${REPO_URL}/releases/tag/${TAG}"
  open "${REPO_URL}/actions" >/dev/null 2>&1 || true
fi
