#!/usr/bin/env bash

# Sets up for if a failure happens
set -euo pipefail

# Checks if a target is provided
if [ "$#" -ne 1 ]; then
    echo "Usage: $0 <target>"
    exit 1
fi

# Stores the target
TARGET=$1