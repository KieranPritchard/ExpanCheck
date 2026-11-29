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
    echo "[!] No links found at $LINKS, skipping nuclei." >&2
    exit 0
fi

AUTH_ARGS=()
if [ -n "$COOKIE" ]; then
  AUTH_ARGS=(-H "Cookie: $COOKIE")
fi

echo "[*] Detecting WAF/firewall..."
nuclei -l "$LINKS" -t http/technologies/waf-detect.yaml "${AUTH_ARGS[@]+"${AUTH_ARGS[@]}"}" -o "$OUT/nuclei-waf.txt"

echo "[*] Detecting CVEs..."
nuclei -l "$LINKS" -t http/cves/ "${AUTH_ARGS[@]+"${AUTH_ARGS[@]}"}" -o "$OUT/nuclei-cve.txt"

echo "[*] Detecting file upload vulnerabilities..."
nuclei -l "$LINKS" -tags file-upload,fileupload "${AUTH_ARGS[@]+"${AUTH_ARGS[@]}"}" -o "$OUT/nuclei-file-uploads.txt"

echo "[*] Scanning for exposed logs and backups..."
nuclei -l "$LINKS" -t http/exposures/logs/ -t http/exposures/backups/ "${AUTH_ARGS[@]+"${AUTH_ARGS[@]}"}" -o "$OUT/nuclei-exposures.txt"