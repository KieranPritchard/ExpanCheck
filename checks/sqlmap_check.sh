#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -lt 1 ] || [ "$#" -gt 2 ]; then
  echo "Usage: $0 <results-dir> [cookie]"
  exit 1
fi

OUT=$1
COOKIE=${2:-}
LINKS="$OUT/links.txt"

if [ ! -s "$LINKS" ]; then
  echo "[!] No links found at $LINKS, skipping sqlmap." >&2
  exit 0
fi

sqlmap -m "$LINKS" --batch --random-agent --level 5 --risk 1 --flush-session
sqlmap -m "$LINKS" --batch --random-agent --level 5 --risk 1 --flush-session --forms

if [ -n "$COOKIE" ]; then
  sqlmap -m "$LINKS" --batch --random-agent --level 5 --risk 1 --cookie "$COOKIE"
fi