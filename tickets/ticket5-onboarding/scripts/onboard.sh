#!/usr/bin/env bash
set -euo pipefail

LOG_FILE="${LOG_FILE:-/var/log/employee-lifecycle.log}"

if [ "$#" -lt 1 ]; then
  echo "Usage: $0 <username> [primary_group]" >&2
  exit 1
fi

USERNAME="$1"
PRIMARY_GROUP="${2:-users}"

if id "$USERNAME" >/dev/null 2>&1; then
  echo "Refused: user '$USERNAME' already exists. No changes made." >&2
  exit 1
fi

if ! getent group "$PRIMARY_GROUP" >/dev/null 2>&1; then
  sudo groupadd "$PRIMARY_GROUP"
fi

sudo useradd -m -g "$PRIMARY_GROUP" -s /bin/bash "$USERNAME"
sudo passwd -l "$USERNAME" >/dev/null

TIMESTAMP="$(date -u +"%Y-%m-%dT%H:%M:%SZ")"
printf '%s ACTION=ONBOARD OS=linux USER=%s GROUP=%s HOME=/home/%s\n' \
  "$TIMESTAMP" "$USERNAME" "$PRIMARY_GROUP" "$USERNAME" | sudo tee -a "$LOG_FILE" >/dev/null

echo "Onboarded user '$USERNAME' (password locked until first login setup)."
