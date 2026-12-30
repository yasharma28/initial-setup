#!/usr/bin/env bash
# == Install the photo backup ==
# Copies files instead of using Stow: macOS stops background jobs from reading ~/Documents,
# where this repo lives, so symlinks back into it would fail. Run again after changing anything here.
set -euo pipefail

SOURCE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly SOURCE_DIR
readonly CONFIG_DIR="${HOME}/.config/photo-backup"
readonly LABEL="com.yasharma28.photo-backup"
readonly AGENT="${HOME}/Library/LaunchAgents/${LABEL}.plist"
readonly EX_NOINPUT=66

main() {
  mkdir -p "${CONFIG_DIR}" "$(dirname "${AGENT}")"
  chmod 700 "${CONFIG_DIR}"
  install -m 700 "${SOURCE_DIR}"/{keychain-credentials,photo-backup,photo-backup-auto}.sh "${CONFIG_DIR}/"
  install -m 600 "${SOURCE_DIR}"/{aws-config,filters.txt} "${CONFIG_DIR}/"

  if [[ ! -f "${CONFIG_DIR}/photo-backup.env" ]]; then
    install -m 600 "${SOURCE_DIR}/photo-backup.env.example" "${CONFIG_DIR}/photo-backup.env"
    echo "Fill in ${CONFIG_DIR}/photo-backup.env, then run this again." >&2
    exit "${EX_NOINPUT}"
  fi

  install -m 644 "${SOURCE_DIR}/${LABEL}.plist" "${AGENT}"
  # Fails harmlessly on the first install, when no job is loaded yet.
  launchctl bootout "gui/$(id -u)/${LABEL}" 2>/dev/null || true
  launchctl bootstrap "gui/$(id -u)" "${AGENT}"
  echo "Photo backup installed."
}

main "$@"
