#!/usr/bin/env bash
# == winlib ==
# Shared helpers for files on the Windows PC (`ssh kurama`). Byte-exact copy via
# base64 because cmd's `type` re-encodes UTF-16 files; deletes use -Force (some
# files are ReadOnly) and re-check Test-Path, because Remove-Item failures are
# non-terminating and would otherwise be reported as success. Source, don't run.
readonly WIN_LOG="$HOME/Documents/00-09-system/moves.log"

# Prints ONLY the last output line (callers return one status word). Never use
# it to list things: multi-line output is silently truncated to one line.
win_ps() { # run a PowerShell snippet on kurama, print its last output line
  ssh -n kurama "powershell -NoProfile -EncodedCommand $(printf '%s' "$1" | iconv -t UTF-16LE | base64)" 2>/dev/null |
    tr -d '\r' | grep -v '^#<\|^<Objs' | tail -1
}

# PowerShell single-quoted strings escape ' by doubling it ("Cody's" -> 'Cody''s').
ps_quote() { local q="'"; printf '%s' "${1//$q/$q$q}"; }

win_delete_verified() { # windows path, expected sha256 prefix, reason
  local win_path="$1" want="$2" reason="$3" ps out
  ps="\$p='$(ps_quote "$win_path")'; if(-not (Test-Path -LiteralPath \$p)){'GONE'} elseif((Get-FileHash -LiteralPath \$p).Hash.Substring(0,${#want}).ToLower() -ne '$want'){'CHANGED'} else { try { Remove-Item -LiteralPath \$p -Force -ErrorAction Stop } catch {}; if(Test-Path -LiteralPath \$p){'STILL-EXISTS'} else {'DELETED'} }"
  printf '%s\tINTENT\tdelete\tkurama:%s\t%s sha=%s\n' "$(date +%FT%T)" "$win_path" "$reason" "$want" >> "$WIN_LOG"
  out=$(win_ps "$ps")
  case "$out" in
    DELETED|GONE) printf '%s\tDONE\tdelete\tkurama:%s\t%s (%s)\n' "$(date +%FT%T)" "$win_path" "$reason" "$out" >> "$WIN_LOG"; echo "deleted kurama:$win_path ($out)" ;;
    *) printf '%s\tFAILED\tdelete\tkurama:%s\tresult=%s\n' "$(date +%FT%T)" "$win_path" "$out" >> "$WIN_LOG"; echo "SKIP kurama:$win_path ($out)" >&2 ;;
  esac
}

# Move a file within the PC (e.g. D: -> its own Google Drive G:), so PC-local
# files never pass through the Mac. Refuses to overwrite; an already-moved file
# (destination present, source gone) counts as done so reruns stay quiet.
win_move() { # windows source path, windows destination path
  local src="$1" dst="$2" out
  printf '%s\tINTENT\tmv\tkurama:%s\tkurama:%s\n' "$(date +%FT%T)" "$src" "$dst" >> "$WIN_LOG"
  out=$(win_ps "\$s='$(ps_quote "$src")'; \$d='$(ps_quote "$dst")'; \$se=Test-Path -LiteralPath \$s; \$de=Test-Path -LiteralPath \$d; if(\$de -and -not \$se){'ALREADY'} elseif(\$de){'EXISTS'} elseif(-not \$se){'NO-SOURCE'} else { New-Item -ItemType Directory -Force -Path (Split-Path \$d) | Out-Null; Move-Item -LiteralPath \$s -Destination \$d; if(Test-Path -LiteralPath \$d){'MOVED'} else {'FAILED'} }")
  case "$out" in
    MOVED)
      printf '%s\tDONE\tmv\tkurama:%s\tkurama:%s\n' "$(date +%FT%T)" "$src" "$dst" >> "$WIN_LOG"
      echo "OK  kurama:$src -> $dst" ;;
    ALREADY) printf '%s\tDONE\tmv\tkurama:%s\tkurama:%s (already moved)\n' "$(date +%FT%T)" "$src" "$dst" >> "$WIN_LOG"; echo "done earlier: kurama:$dst" ;;
    *) printf '%s\tFAILED\tmv\tkurama:%s\tresult=%s\n' "$(date +%FT%T)" "$src" "$out" >> "$WIN_LOG"; echo "SKIP kurama:$src ($out)" >&2 ;;
  esac
}

# Move a folder across drives (C: -> D:), where Move-Item can't rename. robocopy
# /MOVE copies then deletes; success requires the file count to match and the
# source to be gone, so a partial copy is reported as FAILED, never as done.
win_move_dir() { # windows source dir, windows destination dir
  local src="$1" dst="$2" out
  printf '%s\tINTENT\tmv\tkurama:%s\tkurama:%s\n' "$(date +%FT%T)" "$src" "$dst" >> "$WIN_LOG"
  out=$(win_ps "\$s='$(ps_quote "$src")'; \$d='$(ps_quote "$dst")'; if(-not (Test-Path -LiteralPath \$s)){ if(Test-Path -LiteralPath \$d){'ALREADY'} else {'NO-SOURCE'} } elseif(Test-Path -LiteralPath \$d){'EXISTS'} else { \$n=(Get-ChildItem -LiteralPath \$s -Recurse -File -Force).Count; robocopy \$s \$d /E /MOVE /R:1 /W:1 /NFL /NDL /NJH /NJS /NP | Out-Null; \$m=(Get-ChildItem -LiteralPath \$d -Recurse -File -Force).Count; if((\$m -eq \$n) -and -not (Test-Path -LiteralPath \$s)){'MOVED'} else {'FAILED n='+\$n+' m='+\$m} }")
  case "$out" in
    MOVED) printf '%s\tDONE\tmv\tkurama:%s\tkurama:%s\n' "$(date +%FT%T)" "$src" "$dst" >> "$WIN_LOG"; echo "OK  kurama:$src -> $dst" ;;
    ALREADY) printf '%s\tDONE\tmv\tkurama:%s\tkurama:%s (already moved)\n' "$(date +%FT%T)" "$src" "$dst" >> "$WIN_LOG"; echo "done earlier: kurama:$dst" ;;
    *) printf '%s\tFAILED\tmv\tkurama:%s\tresult=%s\n' "$(date +%FT%T)" "$src" "$out" >> "$WIN_LOG"; echo "SKIP kurama:$src ($out)" >&2 ;;
  esac
}

# Remove empty folders under a root, deepest first; never touches a folder
# that still holds a file (desktop.ini counts as empty clutter).
win_remove_empty_dirs() { # windows root dir
  win_ps "\$r='$(ps_quote "$1")'; if(Test-Path -LiteralPath \$r){ Get-ChildItem -LiteralPath \$r -Recurse -Force -Filter desktop.ini | Remove-Item -Force; \$dirs=@(Get-ChildItem -LiteralPath \$r -Recurse -Directory -Force | Sort { \$_.FullName.Length } -Descending) + @(Get-Item -LiteralPath \$r); \$c=0; foreach(\$x in \$dirs){ if(-not (Get-ChildItem -LiteralPath \$x.FullName -Force)){ Remove-Item -LiteralPath \$x.FullName -Force; \$c++ } }; 'removed '+\$c+' empty folders under '+\$r } else { 'gone: '+\$r }"
}
