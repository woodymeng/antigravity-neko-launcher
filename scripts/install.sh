#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MASCOT="neon"
NO_BUILD=0

for arg in "$@"; do
  case "$arg" in
    --no-build) NO_BUILD=1 ;;
    neon|carbon|hydrogen|NEON|CARBON|HYDROGEN)
      MASCOT="$(echo "$arg" | tr '[:upper:]' '[:lower:]')"
      ;;
    -h|--help)
      echo "Usage: ./scripts/install.sh [neon|carbon|hydrogen] [--no-build]"
      exit 0
      ;;
    *)
      echo "ERROR: Unknown argument '$arg'. Usage: ./scripts/install.sh [neon|carbon|hydrogen] [--no-build]" >&2
      exit 1
      ;;
  esac
done

TARGET_APP="/Applications/Antigravity Studio.app"
DIST_APP="$ROOT_DIR/dist/Antigravity Studio.app"

if [[ "$NO_BUILD" -eq 0 || ! -d "$DIST_APP" ]]; then
  "$ROOT_DIR/scripts/build.sh" "$MASCOT"
fi

if [[ ! -w "/Applications" ]]; then
  echo "ERROR: /Applications is not writable by current user." >&2
  exit 1
fi

if [[ -e "$TARGET_APP" || -L "$TARGET_APP" ]]; then
  bundle_id="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$TARGET_APP/Contents/Info.plist" 2>/dev/null || true)"
  if [[ -L "$TARGET_APP" || "$bundle_id" != "com.github.antigravity-neko-launcher" ]]; then
    echo "Refusing to remove an unrelated app at $TARGET_APP" >&2
    exit 1
  fi
fi

STAGE_APP="/Applications/.Antigravity Studio.app.stage.$$"
rm -rf "$STAGE_APP"
ditto "$DIST_APP" "$STAGE_APP"
rm -rf "$TARGET_APP"
mv "$STAGE_APP" "$TARGET_APP"
touch "$TARGET_APP"

echo "Installed: $TARGET_APP (mascot: $MASCOT)"
