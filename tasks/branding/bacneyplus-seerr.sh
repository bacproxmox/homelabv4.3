#!/usr/bin/env bash
set -Eeuo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
source "$DIR/../lib/core-bridge.sh"
source "$DIR/_simple-branding.sh"

MODE="${1:-status}"
case "$MODE" in apply|status|restore) ;; *) echo "Usage: $0 apply|status|restore"; exit 2 ;; esac

if [[ "$MODE" == "apply" ]]; then
  echo "Bacneyplus / Seerr branding and login repair"
  run_v4_core "config/seerr/full-auto-config.sh"
fi

vm_sudo_bash 102 <<REMOTE
set -Eeuo pipefail
SETTINGS="/opt/homelab/seerr/config/settings.json"
TITLE="Bacneyplus"
if [ "$MODE" = "restore" ]; then TITLE="Seerr"; fi
echo "Bacneyplus / Seerr status: $MODE"
if [ ! -f "\$SETTINGS" ]; then
  echo "Seerr settings not found: \$SETTINGS"
  docker ps --format 'table {{.Names}}\t{{.Status}}' | grep -E 'hb-seerr|NAMES' || true
  exit 0
fi
if [ "$MODE" = "status" ]; then
  jq -r '.main.applicationTitle // empty, .main.localLogin // empty, .main.mediaServerLogin // empty' "\$SETTINGS" || true
  docker ps --format 'table {{.Names}}\t{{.Status}}' | grep -E 'hb-seerr|NAMES' || true
  exit 0
fi
python3 - "\$SETTINGS" "\$TITLE" <<'PY'
import json, sys
path, title = sys.argv[1], sys.argv[2]
with open(path, encoding="utf-8") as handle:
    data = json.load(handle)
data.setdefault("main", {})["applicationTitle"] = title
data["main"]["localLogin"] = True
data["main"]["mediaServerLogin"] = True
with open(path, "w", encoding="utf-8") as handle:
    json.dump(data, handle, ensure_ascii=False, indent=2)
PY
cd /opt/homelab/seerr
docker compose restart seerr >/dev/null || docker restart hb-seerr >/dev/null || true
echo "OK: Seerr title set to \$TITLE"
REMOTE
