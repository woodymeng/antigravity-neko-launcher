#!/usr/bin/env bash
set -euo pipefail

TARGET_APP="/Applications/Antigravity Studio.app"
CFG_DIR="$HOME/.config/antigravity-neko"
PURGE_CONFIG=0

for arg in "$@"; do
  case "$arg" in
    --purge-config) PURGE_CONFIG=1 ;;
    -h|--help)
      echo "Usage: ./scripts/uninstall.sh [--purge-config]"
      exit 0
      ;;
    *)
      echo "ERROR: Unknown argument '$arg'. Usage: ./scripts/uninstall.sh [--purge-config]" >&2
      exit 1
      ;;
  esac
done

if [[ -e "$TARGET_APP" || -L "$TARGET_APP" ]]; then
  bundle_id="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$TARGET_APP/Contents/Info.plist" 2>/dev/null || true)"
  if [[ -L "$TARGET_APP" || "$bundle_id" != "com.github.antigravity-neko-launcher" ]]; then
    echo "Refusing to remove an unrelated app at $TARGET_APP" >&2
    exit 1
  fi
fi

if [[ -d "$TARGET_APP" ]]; then
  rm -rf "$TARGET_APP"
  echo "Removed: $TARGET_APP"
else
  echo "Not found: $TARGET_APP (already uninstalled)"
fi

if [[ "$PURGE_CONFIG" -eq 1 ]]; then
  if [[ -d "$CFG_DIR" ]]; then
    rm -rf "$CFG_DIR"
    echo "Removed config: $CFG_DIR"
  else
    echo "Config directory not found: $CFG_DIR"
  fi
elif [[ -d "$CFG_DIR" ]]; then
  echo "User config preserved at $CFG_DIR (pass --purge-config to delete)"
fi

echo "Done! Original /Applications/Antigravity.app was never modified."
