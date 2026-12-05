#!/usr/bin/env bash
set -euo pipefail

usage() {
    printf 'usage: %s <level>\n' "$0" >&2
    exit 1
}

if [ "$#" -ne 1 ]; then
    usage
fi

level="$1"

case "$level" in
    ''|*[!0-9]*)
        printf "error: level must be a number, got '%s'\n" "$level" >&2
        exit 1
        ;;
esac

ssh "bandit${level}@bandit.labs.overthewire.org" -p 2220
