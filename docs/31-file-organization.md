# File organization

One numbered library standard for every machine (macOS, Windows, Linux) and
cloud (Google Drive, OneDrive), plus the small, logged tools used to migrate
files into it. The personal index (which employer, which pet, which archive)
is kept privately in `~/Documents/00-09-system/00-index.md`; this page is the
reusable part.

## Rules

1. **Path = area / category / item.** Areas are `NN-NN-name`, categories are
   `NN-name`. The two-digit category code is the address: "it's in 13" means
   `10-19-life-admin/13-payroll`.
2. **Names we control:** lowercase, only `a-z 0-9 - _ .`. Hyphen between
   words, underscore between fields. Linux is case-sensitive, macOS/Windows
   are not, and Windows forbids `\ / : * ? " < > |`.
3. **File names describe themselves:** `YYYY-MM-DD_what_who.ext`, at the
   precision the record has (`2024-10-15`, `2024-10`, `2024`).
4. **One Home per area.** Each area lives in exactly one place (see the
   table); any other copy is a sync or backup, never edited. Machine-local
   areas stay on their machine; only the clouds are shared.
5. **Duplicates:** byte-identical copies keep one. Differing versions are all
   kept, ordered by date in the name.
6. **Secrets never live in folders.** Passwords, recovery keys, 2FA backups
   and identity scans go in the password manager; `11-identity` only lists
   what exists.
7. **Leave app-managed folders alone:** photo/music libraries, game saves,
   OS-redirected Desktop/Documents/Pictures, cloud sync roots, git internals.
8. **Google-native files** (`.gdoc`, `.gsheet`) can't leave Google Drive; they
   are filed in Drive under the same codes even when the area's Home is
   elsewhere.
9. **Code:** `51-code/<github-owner>/<repo>`, matching `github.com/<owner>/<repo>`.

## Areas

| Area | Home | Categories |
|---|---|---|
| 00-09 system | every device | 00-index.md, 01-inbox, 02-<notes-vault> |
| 10-19 life-admin | Google Drive | 11-identity, 12-tax (`us/YYYY`, `in/fyYYYY-YY`), 13-payroll, 14-house, 15-health, 16-insurance, 17-banking-investing, 18-pets, 19-vehicles |
| 20-29 career | Google Drive | 21-resumes, 22-employers, 23-education-certs, 24-immigration |
| 30-39 learning | local | 31-books, 32-courses, 33-college, 34-exam-prep |
| 40-49 work | local | 41-code, 42-docs, 43-data, 44-company-assets |
| 50-59 projects | local | 51-code, 53-scripts |
| 60-69 media | OneDrive (photos), local (video, music) | 61-photos, 62-video, 63-music, 64-wallpapers, 65-photography |
| 70-79 software | local | 71-installers, 72-emulation, 73-licenses |
| 80-89 | OneDrive | reserved for a family member's own area |
| 90-99 archive | OneDrive | one category per closed chapter |

Create the skeleton with `scripts/create_documents_tree.sh local|gdrive|onedrive [root]`.

## Migration tools

Stowed by the `documents` package into `~/Documents/00-09-system/`. Every
operation writes a tab-separated line to `moves.log` *before* acting (INTENT)
and after (DONE/FAILED), so an interrupted run says exactly what to check, and
DONE lines replayed newest-first with src/dst swapped undo a batch.

| Tool | Does |
|---|---|
| `mvlog.sh src dst` | logged move; creates parents, never overwrites |
| `rmlog.sh path sha-prefix reason` | logged delete, only if the file's SHA-256 still starts with the given prefix |
| `oplib.sh` | `op_upload_verified file title tags`: store a file in 1Password and prove the stored copy is byte-identical |
| `winlib.sh` | Windows host over ssh: `win_move`, `win_move_dir` (robocopy, count-verified), `win_delete_verified`, `win_remove_empty_dirs` |

Workflow per batch: audit read-only, write a review list, get decisions,
run a migration script of `mvlog`/`win_move` lines, queue every delete for a
final cleanup pass.

## Gotchas learned the hard way

- **Windows Defender Controlled Folder Access** silently blocks scripted
  deletes in protected folders (Videos, Documents, Pictures). Verify with
  `Test-Path` afterwards; never trust the exit status.
- **Two machines creating the same cloud folder at once** makes a
  `name (1)` twin in Google Drive. Don't run concurrent batches that create
  the same Drive folder.
- **1Password CLI:** a `.` in a field label means section.field — escape it
  (`name\.pdf[file]=path`); `op` inside a `while read` loop needs `</dev/null`.
- **zsh:** never name a local variable `path` (it is tied to `PATH`).
- **PowerShell over ssh:** `ssh -n` (or it eats the loop's stdin), pass
  scripts with `-EncodedCommand` (UTF-16LE base64), and double `'` inside
  single-quoted paths.
- **macOS screenshot names** contain U+202F (narrow no-break space) before
  `AM`/`PM`.
