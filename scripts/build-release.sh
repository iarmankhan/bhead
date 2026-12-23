#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ $(uname -s) == Linux ]]; then
    export BLOOD_CC="$PWD/scripts/clang-static"
fi
blood build --release -o bhead
if [[ $(uname -s) == Linux ]]; then
    # Reject an unexpected dynamic fallback or a non-position-independent build.
    headers=$(LC_ALL=C readelf -hl bhead)
    if [[ $headers == *INTERP* ]] || ! grep -Eq 'Type: +DYN ' <<<"$headers"; then
        echo 'Expected a static PIE executable' >&2
        exit 1
    fi
fi
