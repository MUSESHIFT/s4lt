#!/bin/bash
# Fail if anything under a directory needs a newer glibc than allowed.
# Usage: check-glibc.sh DIR MAX_VERSION    e.g. check-glibc.sh AppDir 2.35
set -euo pipefail

DIR="$1"
MAX="$2"
newest=0
elfs=0
too_new=()

while IFS= read -r -d '' f; do
    [ "$(head -c 4 "$f" | od -An -tx1 | tr -d ' ')" = 7f454c46 ] || continue
    elfs=$((elfs + 1))
    need=$(objdump -T "$f" | { grep -F '*UND*' || true; } \
        | { grep -oE 'GLIBC_[0-9]+(\.[0-9]+)+' || true; } | sed 's/GLIBC_//' | sort -Vu | tail -n 1)
    [ -n "$need" ] || continue
    newest=$(printf '%s\n' "$newest" "$need" | sort -V | tail -n 1)
    if [ "$(printf '%s\n' "$MAX" "$need" | sort -V | tail -n 1)" != "$MAX" ]; then
        too_new+=("  glibc $need: ${f#"$DIR"/}")
    fi
done < <(find "$DIR" -type f -print0)

if [ "$elfs" -eq 0 ]; then
    echo "ERROR: no ELF files found in $DIR" >&2
    exit 1
fi
if [ "${#too_new[@]}" -gt 0 ]; then
    echo "ERROR: these files need a newer glibc than $MAX:" >&2
    printf '%s\n' "${too_new[@]}" >&2
    exit 1
fi
echo "glibc check passed: $elfs ELF files, newest requirement $newest (limit $MAX)"
