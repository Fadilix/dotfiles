#!/usr/bin/env bash
# Backs up every config this setup manages, without changing anything.
#
#   ./backup.sh            make a dated backup in ~/.dotfiles-backups
#   ./backup.sh --list     list the backups

set -euo pipefail
source "$(dirname "$(readlink -f "$0")")/lib/common.sh"

case ${1:-} in
  --list)
    title "Hyprland dotfiles" "backups"
    printf '\n'
    original=$(original_backup || true)
    found=0
    while IFS= read -r dir; do
      found=1
      mark=''
      [ "$dir" = "$original" ] && mark='  (before the first install)'
      printf '      %s  %s%-12s %6s%s%s\n' "$(basename "$dir")" "$DIM" "$(backup_reason "$dir")" "$(du -sh "$dir" | cut -f1)" "$RESET" "$mark"
    done < <(list_backups)
    [ "$found" = 1 ] || info "No backups yet in $BACKUP_ROOT"
    printf '\n'
    ;;
  -h|--help) sed -n '2,5p' "$0" | sed 's/^# \{0,1\}//' ;;
  '')
    require_arch
    title "Hyprland dotfiles" "backup"
    printf '\n'
    dest=$(make_backup manual)
    ok "Saved to $dest"
    info "./restore.sh --list to bring it back"
    printf '\n'
    ;;
  *) die "Unknown option: $1 (see --help)" ;;
esac
