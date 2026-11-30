#!/usr/bin/env bash
# Move one path to an exact destination with a write-ahead entry in moves.log:
# INTENT is written before the mv, DONE after. A crash leaves a dangling INTENT
# whose src/dst tell you exactly what state to check. Undo = replay DONE lines
# newest-first with src/dst swapped. Refuses to overwrite.
set -euo pipefail
src="$1"; dst="$2"
log="$HOME/Documents/00-09-system/moves.log"
[ -e "$src" ] || [ -L "$src" ] || { echo "SKIP missing: $src"; exit 0; }
[ -e "$dst" ] && { echo "SKIP exists: $dst"; exit 0; }
mkdir -p "$(dirname "$dst")"
printf '%s\tINTENT\tmv\t%s\t%s\n' "$(date +%FT%T)" "$src" "$dst" >> "$log"
mv "$src" "$dst"
printf '%s\tDONE\tmv\t%s\t%s\n' "$(date +%FT%T)" "$src" "$dst" >> "$log"
echo "OK  ${src#$HOME/} -> ${dst#$HOME/}"
