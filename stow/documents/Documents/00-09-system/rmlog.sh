#!/usr/bin/env bash
# == rmlog ==
# Delete one file only if its SHA-256 still starts with the expected prefix,
# with INTENT/DONE entries in moves.log (same write-ahead format as mvlog.sh).
# The hash guard means a reviewed delete list can't remove a file that changed
# after review. Usage: rmlog.sh <path> <sha256-prefix> <reason>
set -euo pipefail
path="$1"; want="$2"; reason="$3"
log="$HOME/Documents/00-09-system/moves.log"
[[ -e "$path" ]] || { echo "already gone: $path"; exit 0; }
got=$(shasum -a 256 "$path" | cut -c1-${#want})
[[ "$got" == "$want" ]] || { echo "SKIP hash changed: $path" >&2; exit 0; }
printf '%s\tINTENT\tdelete\t%s\t%s sha=%s\n' "$(date +%FT%T)" "$path" "$reason" "$got" >> "$log"
rm -- "$path"
printf '%s\tDONE\tdelete\t%s\t%s sha=%s\n' "$(date +%FT%T)" "$path" "$reason" "$got" >> "$log"
echo "deleted $path"
