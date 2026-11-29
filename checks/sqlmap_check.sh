#!/usr/bin/env bash
set -euo pipefail

# Checks if the commands needed have been provided
if [ "$#" -lt 1 ] || [ "$#" -gt 2 ]; then
  echo "Usage: $0 <results-dir> [cookie]"
  exit 1
fi

# Stores the variables needed to run the script
OUT=$1
COOKIE=${2:-}
LINKS="$OUT/links.txt"

# Checks if there are links provided
if [ ! -s "$LINKS" ]; then
    echo "[!] No links found at $LINKS, skipping sqlmap." >&2
    exit 0
fi

# Runs sqlmap against the links
sqlmap -m "$LINKS" --batch --random-agent --risk 1 --flush-session
sqlmap -m "$LINKS" --batch --random-agent --risk 1 --flush-session --forms

if [ -n "$COOKIE" ]; then
    sqlmap -m "$LINKS" --batch --random-agent --risk 1 --cookie "$COOKIE"
fi