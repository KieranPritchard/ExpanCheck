#!/usr/bin/env bash

# Stop on errors, unset variables and failed pipes
set -euo pipefail

# Target is required, cookie is optional
if [ "$#" -lt 1 ] || [ "$#" -gt 2 ]; then
  echo "Usage: $0 <target> [cookie]"
  exit 1
fi

TARGET=$1
COOKIE=${2:-}
OUT="results/$TARGET"

# Any URL that matches these will be dropped
static_files='\.(js|jsx|ts|tsx|css|png|jpe?g|gif|svg|ico|webp|woff2?|ttf|eot|otf|mp4|webm|mp3|pdf|zip|gz|map)(\?|$)'
js_junk='i\.visualviewport|r\.dom\.|l\.number|i\.document'
static_params='=[^&]*\.(htm|html|txt|xml|json|md)(&|$)'
exclude="$static_files|$js_junk|$static_params"

# Find subdomains for the target. Skips with a warning if subfinder isn't
# installed, instead of failing the whole run.
find_subdomains() {
  if ! command -v subfinder >/dev/null 2>&1; then
    echo "[!] subfinder is not installed. Skipping subdomain discovery." >&2
    return
  fi
  echo "[*] Discovering subdomains for $TARGET..." >&2
  subfinder -d "$TARGET" -silent
}

# Crawl one host and keep only URLs that stay on that host. A failed or
# missing katana run is logged and skipped rather than stopping the script,
# so one bad host doesn't take the rest of the run down with it.
crawl() {
    local host=$1
    local args=(-u "http://$host" -d 3 -silent -nc -jc)
    if [ -n "$COOKIE" ]; then
        args+=(-H "Cookie: $COOKIE")
    fi

  if ! command -v katana >/dev/null 2>&1; then
    echo "[!] katana is not installed. Skipping page discovery." >&2
    return
  fi

  echo "[*] Discovering pages for $host..." >&2

  local output=""
  if ! output=$(katana "${args[@]}" </dev/null 2>/dev/null); then
    echo "[!] Encountered error crawling $host, skipping." >&2
    return
  fi

  printf '%s\n' "$output" | grep -E "^https?://$host(/|\?|\#|$)" || true
}

mkdir -p "$OUT"

# Find subdomains
find_subdomains | sort -u > "$OUT/subs.txt"

# Crawl the target and every subdomain, then filter.
# `|| true` after the loop stops `set -e` from killing the whole pipeline
# if an individual crawl call reports an error.
{ echo "$TARGET"; cat "$OUT/subs.txt"; } \
  | while read -r host; do
      crawl "$host" | while read -r link; do
        echo "[*] Discovered page for $host: $link" >&2
        echo "$link"
      done
    done \
  | { grep -Eiv "$exclude" || true; } \
  | sort -u > "$OUT/links.txt"

echo "[*] Done: $(wc -l < "$OUT/subs.txt" | tr -d ' ') subdomains, $(wc -l < "$OUT/links.txt" | tr -d ' ') links -> $OUT" >&2

# Run each check, passing it the results folder and cookie
for f in checks/*; do
  [ -e "$f" ] || continue
  [ -x "$f" ] || continue
  "$f" "$OUT" "$COOKIE"
done