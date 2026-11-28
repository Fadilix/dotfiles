#!/usr/bin/env bash
# Puts back the configs you had before installing, and can remove the
# packages the install added.
#
#   ./restore.sh                   restore the setup from before the first install
#   ./restore.sh --list            choose from all backups
#   ./restore.sh --backup NAME     restore a specific backup (see ./backup.sh --list)
#   ./restore.sh --dry-run         show what would happen, change nothing
#   ./restore.sh --yes             no questions, default answers
#
# Your current configs are backed up first, so a restore can be undone too.

set -euo pipefail
source "$(dirname "$(readlink -f "$0")")/lib/common.sh"

CHOOSE=0 TARGET=''
while [ $# -gt 0 ]; do
  case $1 in
    --dry-run) DRY_RUN=1 ;;
    --yes|-y) ASSUME_YES=1 ;;
    --list) CHOOSE=1 ;;
    --backup) shift; TARGET=${1:-}; [ -n "$TARGET" ] || die "--backup needs a name" ;;
    -h|--help) sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) die "Unknown option: $1 (see --help)" ;;
  esac
  shift
done

pick_backup() {
  local backups=() dir i=1 choice original
  mapfile -t backups < <(list_backups)
  [ ${#backups[@]} -gt 0 ] || die "No backups found in $BACKUP_ROOT"
  original=$(original_backup || true)
  for dir in "${backups[@]}"; do
    local mark=''
    [ "$dir" = "$original" ] && mark='  (before the first install)'
    printf '      %s%2d%s  %s  %s%-12s%s%s\n' "$ACCENT" "$i" "$RESET" "$(backup_date "$dir")" "$DIM" "$(backup_reason "$dir")" "$mark" "$RESET" >&2
    i=$((i + 1))
  done
  printf '\n      %s?%s  Restore which one? %s[1-%s]%s ' "$ACCENT" "$RESET" "$DIM" "${#backups[@]}" "$RESET" >&2
  read -r choice
  [[ $choice =~ ^[0-9]+$ ]] && [ "$choice" -ge 1 ] && [ "$choice" -le ${#backups[@]} ] || die "No backup chosen."
  printf '%s\n' "${backups[$((choice - 1))]}"
}

restore_from() {
  local src=$1 state path
  while IFS=$'\t' read -r state path; do
    [ -n "$path" ] || continue
    case $path in /*|*..*) warn "skipped unsafe path in manifest: $path"; continue ;; esac
    if [ -e "$HOME/$path" ] || [ -L "$HOME/$path" ]; then
      run rm -rf "${HOME:?}/$path"
    fi
    if [ "$state" = present ]; then
      run mkdir -p "$HOME/$(dirname "$path")"
      run cp -a "$src/files/$path" "$HOME/$path"
      ok "restored ~/$path"
    else
      info "removed ~/$path (it did not exist before)"
    fi
  done < "$src/manifest"
}

remove_added_packages() {
  [ -s "$ADDED_PACKAGES_FILE" ] || { info "The install did not add any packages."; return; }
  local still=() p
  while IFS= read -r p; do
    [ -n "$p" ] && is_installed "$p" && still+=("$p")
  done < "$ADDED_PACKAGES_FILE"
  [ ${#still[@]} -gt 0 ] || { info "The packages the install added are already gone."; return; }

  section "Packages"
  info "The install added ${#still[@]} packages you did not have before:"
  columns "${still[@]}"
  confirm "Remove them too (with their unused dependencies)?" n || { info "Packages kept."; return; }
  local removing=()
  mapfile -t removing < <(pacman -Rns --print --print-format '%n' "${still[@]}" 2>/dev/null)
  if [ ${#removing[@]} -gt ${#still[@]} ]; then
    info "With their unused dependencies, pacman removes ${#removing[@]}:"
    columns "${removing[@]}"
  fi
  if run sudo pacman -Rns "${still[@]}"; then
    [ "$DRY_RUN" = 1 ] || rm -f "$ADDED_PACKAGES_FILE"
    ok "packages removed"
  else
    warn "pacman did not remove them; nothing was changed"
  fi
}

main() {
  require_arch
  title "Hyprland dotfiles" "restore"
  [ "$DRY_RUN" = 1 ] && { printf '\n'; warn "Dry run. Nothing will be changed."; }
  printf '\n'
  local src
  if [ -n "$TARGET" ]; then
    src="$BACKUP_ROOT/$(basename "$TARGET")"
  elif [ "$CHOOSE" = 1 ]; then
    src=$(pick_backup)
  else
    src=$(original_backup || true)
    [ -n "$src" ] || die "No original backup recorded. Choose one with ./restore.sh --list"
  fi
  [ -f "$src/manifest" ] || die "Not a backup: $src"

  [ "$CHOOSE" = 1 ] && printf '\n'
  para "Puts back the configs from $(backup_date "$src")"
  para "$src"
  [ "$src" = "$(original_backup || true)" ] && para "This is your setup from before the first install."
  confirm "Replace your current configs with this backup?" y || { info "Nothing changed."; exit 0; }

  section "Safety backup"
  ok "current configs saved to $(make_backup pre-restore)"

  section "Configs"
  restore_from "$src"

  remove_added_packages

  section "Done"
  if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && [ "$DRY_RUN" = 0 ]; then
    hyprctl reload >/dev/null 2>&1 || true
  fi
  printf '\n'
  para "Log out and back in so every app picks up the restored configs."
  printf '\n'
}

main
