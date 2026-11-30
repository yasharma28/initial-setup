#!/usr/bin/env bash
# == create_documents_tree.sh ==
# Creates the numbered (Johnny.Decimal) library skeleton described in
# docs/31-file-organization.md. Each area has one Home (local disk, Google
# Drive or OneDrive), so the script only creates the areas that belong to the
# root you point it at; the same area never exists in two places.
# Idempotent: mkdir -p only, never moves or deletes anything.
set -euo pipefail

readonly EX_USAGE=64

# home|area/category — keep in sync with docs/31-file-organization.md.
readonly TREE=(
  "all|00-09-system/01-inbox"
  "gdrive|10-19-life-admin/11-identity"
  "gdrive|10-19-life-admin/12-tax"
  "gdrive|10-19-life-admin/13-payroll"
  "gdrive|10-19-life-admin/14-house"
  "gdrive|10-19-life-admin/15-health"
  "gdrive|10-19-life-admin/16-insurance"
  "gdrive|10-19-life-admin/17-banking-investing"
  "gdrive|10-19-life-admin/18-pets"
  "gdrive|10-19-life-admin/19-vehicles"
  "gdrive|20-29-career/21-resumes"
  "gdrive|20-29-career/22-employers"
  "gdrive|20-29-career/23-education-certs"
  "gdrive|20-29-career/24-immigration"
  "local|30-39-learning/31-books"
  "local|30-39-learning/32-courses"
  "local|30-39-learning/33-college"
  "local|30-39-learning/34-exam-prep"
  "local|40-49-work/41-code"
  "local|40-49-work/42-docs"
  "local|40-49-work/43-data"
  "local|40-49-work/44-company-assets"
  "local|50-59-projects/51-code"
  "local|50-59-projects/53-scripts"
  "onedrive|60-69-media/61-photos"
  "local|60-69-media/62-video"
  "local|60-69-media/63-music"
  "local|60-69-media/64-wallpapers"
  "local|60-69-media/65-photography"
  "local|70-79-software/71-installers"
  "local|70-79-software/72-emulation"
  "local|70-79-software/73-licenses"
  "onedrive|90-99-archive"
)

usage() {
  echo "usage: $0 local|gdrive|onedrive [root]   (default root: \$HOME/Documents for local)" >&2
  exit "${EX_USAGE}"
}

main() {
  local home="${1:-}" root="${2:-}" entry entry_home path
  [[ "${home}" =~ ^(local|gdrive|onedrive)$ ]] || usage
  if [[ -z "${root}" ]]; then
    [[ "${home}" == "local" ]] || usage
    root="${HOME}/Documents"
  fi
  for entry in "${TREE[@]}"; do
    entry_home="${entry%%|*}"
    path="${entry#*|}"
    [[ "${entry_home}" == "${home}" || "${entry_home}" == "all" ]] || continue
    mkdir -p "${root}/${path}"
    echo "ok  ${root}/${path}"
  done
}

main "$@"
