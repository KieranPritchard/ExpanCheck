#!/usr/bin/env bash

# Sets up for if a failure happens
set -euo pipefail

# Checks if a target is provided
if [ "$#" -ne 1 ]; then
    echo "Usage: $0 <target> <cookie>"
    exit 1
fi

# Helper function to crawl the host and keep only URLs that stay on that host
crawl() {
  local host=$1
  katana -u "http://$host" -d 3 -silent -nc -jc </dev/null \
    | grep -E "^https?://$host(/|\?|$)" || true
}

# Stores the arguements
TARGET=$1
COOKIE=$2
OUT="$TARGET results"

# Any url that matches these will be dropped
static_files='\.(js|jsx|ts|tsx|css|png|jpe?g|gif|svg|ico|webp|woff2?|ttf|eot|otf|mp4|webm|mp3|pdf|zip|gz|map)(\?|$)'
js_junk='i\.visualviewport|r\.dom\.|l\.number|i\.document'
static_params='=[^&]*\.(htm|html|txt|xml|json|md)(&|$)'
exclude="$static_files|$js_junk|$static_params"

# Creates a new results folder for the 
mkdir -p "$out"

# Finds the subdomains on the target
subfinder -d "$TARGET" -silent | sort -u > "$out/subs.txt"

{ echo "$TARGET"; cat "$out/subs.txt"; } \
    | while read -r host; do crawl "$host"; done \
    | { grep -Eiv "$exclude" || true; } \
    | sort -u > "$out/links.txt"