# Photo backup

Copies the photo drive to S3 Glacier Deep Archive when it is plugged in, and once a day while it stays connected. It only adds files and never deletes any.

| File | Role |
|------|------|
| `photo-backup.sh` | The backup itself; try it with `--dry-run` |
| `photo-backup-auto.sh` | Unattended run: log, notification, keeps the Mac awake |
| `com.yasharma28.photo-backup.plist` | Starts the unattended run |
| `keychain-credentials.sh`, `aws-config` | Read the access key from the Keychain |
| `filters.txt` | What gets skipped |
| `install.sh` | Copies everything into place |

## Set up a Mac

1. `brew install rclone` (in `Brewfile.personal`).
2. Save the backup access key in the Keychain: service `photo-backup-aws`, account `photo-backup`, in the JSON format AWS expects from `credential_process`.
3. Run `make photo_backup`, fill in `~/.config/photo-backup/photo-backup.env`, and run it again.

Log: `~/Library/Logs/photo-backup.log`

## Get photos back

The backup key cannot read files. Sign in as an admin, request a restore of the files in S3, wait up to 48 hours, then download them.
