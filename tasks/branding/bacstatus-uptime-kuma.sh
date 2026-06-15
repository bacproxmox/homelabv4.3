#!/usr/bin/env bash
set -Eeuo pipefail
source "$(dirname "$0")/_simple-branding.sh"

MODE="${1:-status}"
case "$MODE" in apply|status|restore) ;; *) echo "Usage: $0 apply|status|restore"; exit 2 ;; esac

vm_sudo_bash 103 <<REMOTE
set -Eeuo pipefail
DB="/opt/homelab/uptime-kuma/data/kuma.db"
TITLE="BacStatus"
if [ "$MODE" = "restore" ]; then TITLE="Uptime Kuma"; fi
echo "BacStatus / Uptime Kuma branding: $MODE"
if [ ! -f "\$DB" ]; then
  echo "Uptime Kuma database not found: \$DB"
  docker ps --format 'table {{.Names}}\t{{.Status}}' | grep -E 'hb-uptime-kuma|NAMES' || true
  exit 0
fi
if [ "$MODE" = "status" ]; then
  sqlite3 "\$DB" "select key,value from setting where key in ('title','siteName','entryPage');" || true
  docker ps --format 'table {{.Names}}\t{{.Status}}' | grep -E 'hb-uptime-kuma|NAMES' || true
  exit 0
fi
apt-get update >/dev/null 2>&1 || true
apt-get install -y sqlite3 >/dev/null 2>&1 || true
sqlite3 "\$DB" "insert or replace into setting(key,value,type) values('title','\$TITLE','general');"
cd /opt/homelab/uptime-kuma
docker compose restart uptime-kuma >/dev/null || docker restart hb-uptime-kuma >/dev/null || true
echo "OK: Uptime Kuma title set to \$TITLE"
REMOTE
