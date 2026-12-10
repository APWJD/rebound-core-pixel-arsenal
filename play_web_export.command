#!/bin/zsh
set -euo pipefail

GAME_DIR="${0:A:h}"
WEB_DIR="$GAME_DIR/build/web"

echo "=================================================="
echo "  REBOUND CORE — GODOT WEB EXPORT LOCAL SERVER    "
echo "=================================================="

if [[ ! -f "$WEB_DIR/index.html" || ! -f "$WEB_DIR/index.wasm" || ! -f "$WEB_DIR/index.pck" ]]; then
  echo "[ERROR] Godot Web export not found at: $WEB_DIR"
  echo "Run ./export_web_itch.command or export 'Web (itch.io)' from Godot first."
  exit 1
fi

PORT=8080
while lsof -Pi :$PORT -sTCP:LISTEN -t >/dev/null 2>&1; do
  PORT=$((PORT + 1))
done

URL="http://127.0.0.1:$PORT/index.html"
echo "[OK] Serving $WEB_DIR at $URL"
echo "[INFO] Keep this terminal window open while playing. Press Ctrl+C to stop."

(sleep 0.6 && open "$URL") &
cd "$WEB_DIR"
exec python3 -m http.server "$PORT" --bind 127.0.0.1
