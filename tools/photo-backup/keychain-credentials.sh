#!/usr/bin/env bash
# == Photo backup key ==
# Hands the backup key to rclone straight from the Mac Keychain, so the key never sits in a plain file.
set -euo pipefail
exec /usr/bin/security find-generic-password -s photo-backup-aws -a photo-backup -w
