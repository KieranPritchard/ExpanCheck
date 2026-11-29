#!/usr/bin/env bash

# Stop on errors, unset variables and failed pipes
set -euo pipefail

# Target is required, cookie is optional
if [ "$#" -lt 1 ] || [ "$#" -gt 2 ]; then
    echo "Usage: $0 <target> [cookie]"
    exit 1
fi

RAW_TARGET=$1
COOKIE=${2:-}

# Accept either a bare host ("example.com") or a full URL
# ("https://example.com:81"). Strip the scheme off for subfinder/katana,
# which both expect a bare host, but remember it so crawled URLs use the
# right one instead of always defaulting to http://.
SCHEME="http"
TARGET="$RAW_TARGET"
if [[ "$RAW_TARGET" == https://* ]]; then
    SCHEME="https"
    TARGET="${RAW_TARGET#https://}"
elif [[ "$RAW_TARGET" == http://* ]]; then
    TARGET="${RAW_TARGET#http://}"
fi
# Drop any trailing path, e.g. example.com/foo -> example.com
TARGET="${TARGET%%/*}"

OUT="results/$TARGET"

# Any URL that matches these will be dropped
static_files='\.(js|jsx|ts|tsx|css|png|jpe?g|gif|svg|ico|webp|woff2?|ttf|eot|otf|mp4|webm|mp3|pdf|zip|gz|map)(\?|$)'
js_junk='i\.visualviewport|r\.dom\.|l\.number|i\.document'
static_params='=[^&]*\.(htm|html|txt|xml|json|md)(&|$)'
exclude="$static_files|$js_junk|$static_params"

# Find subdomains for the target. Skips with a warning if subfinder isn't
# installed, instead of failing the whole run.
find_subdomains() {
    # Checks if the command is installed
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
  local args=(-u "$SCHEME://$host" -d 3 -silent -nc -jc)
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

# Keep only one URL per (path + parameter-name) pattern, e.g. collapse
# showthread.asp?id=0..7 down to a single showthread.asp?id=0 — the
# different values don't matter for finding the injectable endpoint, so
# scanning all eight wastes time for no extra coverage.
dedupe_by_pattern() {
  awk '
  function join_sorted(names,    n, i, j, tmp, arr, out) {
    n = split(names, arr, ",")
    for (i = 1; i <= n; i++)
      for (j = i + 1; j <= n; j++)
        if (arr[j] < arr[i]) { tmp = arr[i]; arr[i] = arr[j]; arr[j] = tmp }
    out = ""
    for (i = 1; i <= n; i++) out = out (i > 1 ? "," : "") arr[i]
    return out
  }
  {
    url = $0
    qpos = index(url, "?")
    if (qpos == 0) {
      key = url
    } else {
      base = substr(url, 1, qpos - 1)
      query = substr(url, qpos + 1)
      hpos = index(query, "#")
      if (hpos > 0) query = substr(query, 1, hpos - 1)
      n = split(query, kvs, "&")
      names = ""
      for (i = 1; i <= n; i++) {
        eq = index(kvs[i], "=")
        name = (eq > 0) ? substr(kvs[i], 1, eq - 1) : kvs[i]
        names = names (names == "" ? "" : ",") name
      }
      key = base "?" join_sorted(names)
    }
    if (!(key in seen)) {
      seen[key] = 1
      print url
    }
  }'
}

mkdir -p "$OUT"

# Find subdomains
find_subdomains | sort -u > "$OUT/subs.txt"

# Crawl the target and every subdomain, filter, then dedupe by pattern.
{ echo "$TARGET"; cat "$OUT/subs.txt"; } \
    | while read -r host; do
        crawl "$host" | while read -r link; do
            echo "[*] Discovered page for $host: $link" >&2
            echo "$link"
        done
        done \
    | { grep -Eiv "$exclude" || true; } \
    | sort -u \
    | dedupe_by_pattern > "$OUT/links.txt"

echo "[*] Done: $(wc -l < "$OUT/subs.txt" | tr -d ' ') subdomains, $(wc -l < "$OUT/links.txt" | tr -d ' ') links -> $OUT" >&2

# Run each check, passing it the results folder and cookie
for f in checks/*; do
    [ -e "$f" ] || continue
    [ -x "$f" ] || continue
    echo "[*] Running $f..." >&2
    if ! "$f" "$OUT" "$COOKIE"; then
        echo "[!] $f exited with a non-zero status, continuing." >&2
    fi
done