#!/usr/bin/env bash
set -euo pipefail

# Checks if the arguements have been provided
if [ "$#" -lt 1 ] || [ "$#" -gt 2 ]; then
  echo "Usage: $0 <results-dir> [cookie]"
  exit 1
fi

# Stores the variables needed to make the program run
OUT=$1
COOKIE=${2:-}
LINKS="$OUT/links.txt"

# Checks if there are links
if [ ! -s "$LINKS" ]; then
    echo "[!] No links found at $LINKS, skipping sqlmap." >&2
    exit 0
fi

# Runs dalfox against the links
dalfox file $LINKS