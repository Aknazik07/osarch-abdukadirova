#!/usr/bin/env bash
set -euo pipefail
trap 'echo "tool.sh: error on line $LINENO" >&2' ERR

usage() {
  echo "Usage: ./tool.sh [disk|users|check <user>|newuser <user>|-h]"
}

check_user() {
  local user="${1:-}"
  if [[ -z "$user" ]]; then
    echo "tool.sh: give a user name, for example: tool.sh check dabenova" >&2
    exit 2
  fi
  if [[ ! "$user" =~ ^[a-z][a-z0-9]{2,15}$ ]]; then
    echo "tool.sh: user name must be 3-16 lowercase letters or digits, got '$user'" >&2
    exit 2
  fi
}

do_disk() { df -h; }
do_users() { who; }
do_check() {
  local user="${1:-}"
  check_user "$user"
  id "$user"
}

do_newuser() {
  local user="${1:-}"
  check_user "$user"
  if id "$user" &>/dev/null; then
    echo "tool.sh: account '$user' already exists - nothing changed" >&2
    exit 3
  fi
  if [[ "$(id -u)" -ne 0 ]]; then
    echo "tool.sh: run with sudo or as root to create '$user'" >&2
    exit 2
  fi
  getent group staff >/dev/null || groupadd staff
  useradd -m -s /bin/bash -G staff "$user"
  chmod 750 "/home/$user"
  passwd "$user"
  chage -d 0 "$user"
}

run_entry() {
  local entry="${1:-}"
  local user="${2:-}"
  case "$entry" in
    disk) do_disk ;;
    users) do_users ;;
    check) do_check "$user" ;;
    newuser) do_newuser "$user" ;;
    -h|--help) usage ;;
    *)
      echo "tool.sh: '$entry' is not an entry. Use disk, users, check or newuser." >&2
      exit 2
      ;;
  esac
}

menu() {
  local entry=""
  local user=""
  echo "1) disk  2) users  3) check  4) newuser"
  printf "Entry: "
  IFS= read -r entry || entry=""
  if [[ "$entry" == "check" || "$entry" == "newuser" ]]; then
    printf "User: "
    IFS= read -r user || user=""
  fi
  run_entry "$entry" "$user"
}

if [[ "$#" -eq 0 ]]; then
  menu
else
  run_entry "${1:-}" "${2:-}"
fi

