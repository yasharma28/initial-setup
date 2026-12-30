#!/usr/bin/env bash
# == Photo backup ==
# Copies new and changed files from the photo drive to S3 Glacier Deep Archive, as the offsite copy.
# Uses "copy", never "sync", so deleting a photo on the drive never touches the backup.
# The key cannot read objects, so file dates in the backup are invisible to it. Two passes cover that:
# one finds new files and changed sizes, the other finds same-size edits made after the last upload.
# Bucket and drive live in photo-backup.env because this repo is public.
# Extra arguments go to rclone, for example --dry-run.
set -euo pipefail

readonly CONFIG_DIR="${HOME}/.config/photo-backup"
readonly FOLDERS=(Backup Photos Videos)
readonly EX_USAGE=64
readonly EX_NOINPUT=66

# A work login in the environment would otherwise win over the backup key.
unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN
export AWS_CONFIG_FILE="${CONFIG_DIR}/aws-config"
export AWS_PROFILE="photo-backup"
export AWS_SHARED_CREDENTIALS_FILE="/dev/null"
export RCLONE_CONFIG="/dev/null"
# Background jobs on a Mac start without the Homebrew folders.
export PATH="/opt/homebrew/bin:/usr/local/bin:${PATH}"

_timestamp() { date -u +'%Y-%m-%dT%H:%M:%SZ'; }
log() { printf '%s [INFO]  %s\n' "$(_timestamp)" "$*"; }
err() { printf '%s [ERROR] %s\n' "$(_timestamp)" "$*" >&2; }

load_settings() {
  local settings="${CONFIG_DIR}/photo-backup.env" name
  if [[ ! -f "${settings}" ]]; then
    err "settings.missing path=${settings} hint='copy photo-backup.env.example'"
    exit "${EX_NOINPUT}"
  fi
  # shellcheck source=/dev/null
  source "${settings}"
  for name in BUCKET DRIVE; do
    if [[ -z "${!name:-}" ]]; then
      err "settings.incomplete name=${name}"
      exit "${EX_USAGE}"
    fi
  done
}

upload_folder() {
  local folder="$1"
  shift
  rclone copy "${DRIVE}/${folder}" ":s3:${BUCKET}/${folder}" \
    --s3-provider AWS --s3-env-auth --s3-region us-east-1 \
    --s3-storage-class DEEP_ARCHIVE --s3-no-check-bucket --s3-no-head \
    --s3-upload-cutoff 1G --s3-chunk-size 64M \
    --fast-list --filter-from "${CONFIG_DIR}/filters.txt" \
    --contimeout 10s --timeout 5m --retries 3 --low-level-retries 5 --retries-sleep 10s \
    --transfers 4 --stats 1m --stats-one-line --log-level INFO "$@"
}

main() {
  local folder
  load_settings
  for folder in "${FOLDERS[@]}"; do
    if [[ ! -d "${DRIVE}/${folder}" ]]; then
      err "folder.missing path=${DRIVE}/${folder}"
      exit "${EX_NOINPUT}"
    fi
    log "folder.upload.started folder=${folder}"
    upload_folder "${folder}" --size-only "$@"
    upload_folder "${folder}" --update --use-server-modtime "$@"
    log "folder.upload.finished folder=${folder}"
  done
}

main "$@"
