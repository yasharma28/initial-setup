#!/usr/bin/env bash
# == Photo backup, automatic run ==
# Started by launchd on every mount and once a day. Separate from photo-backup.sh because only
# unattended runs need a log, a notification and the Mac kept awake.
# Quiet when there is nothing new, since opening any disk image also triggers it.
set -euo pipefail

readonly CONFIG_DIR="${HOME}/.config/photo-backup"
readonly LOG_FILE="${HOME}/Library/Logs/photo-backup.log"

notify() {
  osascript -e "display notification \"$1\" with title \"Photo backup\"" || true
}

main() {
  # shellcheck source=/dev/null
  source "${CONFIG_DIR}/photo-backup.env"
  [[ -d "${DRIVE}" ]] || exit 0

  touch "${LOG_FILE}"
  local lines_before uploaded exit_code=0
  lines_before="$(wc -l <"${LOG_FILE}")"
  caffeinate -i "${CONFIG_DIR}/photo-backup.sh" >>"${LOG_FILE}" 2>&1 || exit_code=$?
  uploaded="$(tail -n "+$((lines_before + 1))" "${LOG_FILE}" | grep -c ': Copied (' || true)"

  if ((exit_code != 0)); then
    notify "Failed after ${uploaded} files. See Library/Logs/photo-backup.log"
    exit "${exit_code}"
  fi
  if ((uploaded > 0)); then
    notify "Finished: ${uploaded} files uploaded"
  fi
}

main "$@"
