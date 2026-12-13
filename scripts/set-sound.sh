#!/usr/bin/env bash
set -euo pipefail

MODE="$(echo "${1:-}" | tr '[:upper:]' '[:lower:]')"
CFG_DIR="$HOME/.config/antigravity-neko"
CFG_FILE="$CFG_DIR/config.json"

case "$MODE" in
  on|true|1)
    ENABLED="true"
    MSG="Sound enabled (starlight chord + meow + '极其～')."
    ;;
  off|false|0|mute)
    ENABLED="false"
    MSG="Sound muted (default)."
    ;;
  *)
    echo "Usage: ./scripts/set-sound.sh <on|off>"
    exit 1
    ;;
esac

mkdir -p "$CFG_DIR"

python3 - "$CFG_FILE" "$ENABLED" <<'PY'
import json, os, sys
cfg_path, enabled_str = sys.argv[1], sys.argv[2]
data = {}
if os.path.exists(cfg_path):
    try:
        with open(cfg_path, "r", encoding="utf-8") as f:
            loaded = json.load(f)
            if not isinstance(loaded, dict):
                raise ValueError("expected a JSON object")
            data = loaded
    except (OSError, ValueError) as error:
        sys.exit(f"Cannot update {cfg_path}: {error}")
data["soundEnabled"] = (enabled_str == "true")
data.setdefault("volume", 0.72)
tmp_path = f"{cfg_path}.tmp.{os.getpid()}"
with open(tmp_path, "w", encoding="utf-8") as f:
    json.dump(data, f, indent=2, ensure_ascii=False)
    f.write("\n")
os.replace(tmp_path, cfg_path)
PY

echo "$MSG Config: $CFG_FILE"
