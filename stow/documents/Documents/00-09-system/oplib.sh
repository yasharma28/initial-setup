#!/usr/bin/env bash
# == oplib ==
# Shared 1Password helpers for migrations: upload a file to the personal
# Private vault and prove the stored copy is byte-identical (download + SHA-256)
# before anything is allowed to delete the original. Lookup-then-act makes
# reruns verify existing items instead of duplicating them. Source, don't run.
readonly OP_ACCOUNT="my.1password.com"
readonly OP_LOG="$HOME/Documents/00-09-system/moves.log"

op_log() { printf '%s\t%s\tvault\t%s\t%s\n' "$(date +%FT%T)" "$1" "$2" "$3" >> "$OP_LOG"; }

op_item_id() {
  op item get "$1" --account "$OP_ACCOUNT" --vault Private --format json 2>/dev/null |
    python3 -c 'import sys,json; print(json.load(sys.stdin)["id"])' 2>/dev/null || true
}

# Args: file path, title, tags. Prints VERIFIED/MISMATCH; returns 1 on mismatch.
op_upload_verified() {
  local file="$1" title="$2" tags="$3" want id got
  want=$(shasum -a 256 "$file" | cut -c1-12)
  id=$(op_item_id "$title")
  if [[ -z "$id" ]]; then
    op_log INTENT "$file" "1Password Private: $title"
    op document create "$file" --account "$OP_ACCOUNT" --vault Private --tags "$tags" --title "$title" >/dev/null
    id=$(op_item_id "$title")
  fi
  got=$(op document get "$id" --account "$OP_ACCOUNT" | shasum -a 256 | cut -c1-12)
  if [[ -n "$want" && "$got" == "$want" ]]; then
    op_log DONE "$file" "1Password Private: $title id=$id sha=$got"
    echo "VERIFIED $got  $title"
  else
    op_log FAILED "$file" "hash mismatch want=$want got=$got id=$id"
    echo "MISMATCH want=$want got=$got  $title" >&2; return 1
  fi
}
