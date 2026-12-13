#!/usr/bin/env bash
set -euo pipefail

MASCOT="${1:-}"
APP_PATH="${2:-/Applications/Antigravity Studio.app}"

if [[ -z "$MASCOT" ]]; then
  echo "Usage: ./scripts/switch-mascot.sh <neon|carbon|hydrogen> [app_path]"
  exit 1
fi

MASCOT="$(echo "$MASCOT" | tr '[:upper:]' '[:lower:]')"
case "$MASCOT" in
  neon|carbon|hydrogen) ;;
  *)
    echo "ERROR: Unknown mascot '$MASCOT'. Choose one of: neon, carbon, hydrogen" >&2
    exit 1
    ;;
esac

RES_DIR="$APP_PATH/Contents/Resources"
if [[ ! -f "$RES_DIR/${MASCOT}.icns" ]]; then
  echo "ERROR: $RES_DIR/${MASCOT}.icns not found. Please build/install Antigravity Studio.app first." >&2
  exit 1
fi

cp -f "$RES_DIR/${MASCOT}.icns" "$RES_DIR/AppIcon.icns"
printf '%s\n' "$MASCOT" > "$RES_DIR/mascot.txt"
codesign --force --sign - "$APP_PATH"
codesign --verify --strict "$APP_PATH"
touch "$APP_PATH"

echo "Switched mascot to '$MASCOT' in $APP_PATH."
echo "Tip: Run 'killall Dock' if the Dock icon takes a moment to refresh."
