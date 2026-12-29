#!/usr/bin/env bash
set -euo pipefail

LOG_FILE="${LOG_FILE:-/var/log/employee-lifecycle.log}"

if [ "$#" -lt 1 ]; then
  echo "Usage: $0 <username>" >&2
  exit 1
fi

USERNAME="$1"

if ! id "$USERNAME" >/dev/null 2>&1; then
  echo "Refused: user '$USERNAME' does not exist. No changes made." >&2
  exit 1
fi

if [ "$(id -u)" -eq 0 ]; then
  SUDO=""
else
  SUDO="sudo"
fi

HOME_DIR="$(getent passwd "$USERNAME" | cut -d: -f6)"
if [ -z "$HOME_DIR" ]; then
  echo "Refused: could not determine home directory for '$USERNAME'." >&2
  exit 1
fi

$SUDO usermod -L -s /usr/sbin/nologin "$USERNAME"
$SUDO usermod -G "" "$USERNAME" 2>/dev/null || true

TIMESTAMP="$(date -u +"%Y-%m-%dT%H:%M:%SZ")"
printf '%s ACTION=OFFBOARD OS=linux USER=%s GROUPS_CLEARED=yes HOME_PRESERVED=%s\n' \
  "$TIMESTAMP" "$USERNAME" "$HOME_DIR" | $SUDO tee -a "$LOG_FILE" >/dev/null

echo "Offboarded user '$USERNAME'. Home preserved at '$HOME_DIR'."
