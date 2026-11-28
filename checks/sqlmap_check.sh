#!/usr/bin/env bash

# Sets up for if a failure happens
set -euo pipefail

# Checks if a target is provided
if [ "$#" -ne 1 ]; then
    echo "Usage: $0 <out> <cookie>"
    exit 1
fi

# Stores the output and the cookies
OUT="$TARGET results"
COOKIE=$2

# Runs a base sqlmap command against the links
sqlmap -m "$OUT/links.txt" --batch --random-agent --level 5 --risk 1 --flush-session
sqlmap -m "$OUT/links.txt" --batch --random-agent --level 5 --risk 1 --flush-session --forms
sqlmap -m "$OUT/links.txt" --batch --random-agent --level 5 --risk 1 --cookie $COOKIE