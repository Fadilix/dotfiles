#!/usr/bin/env bash
# Copies your live configs from ~/.config back into this repo, so changes you
# made on this machine can be committed. Machine-specific files are skipped.
#
#   ./fetch_latest_config.sh            copy everything
#   ./fetch_latest_config.sh --dry-run  show what would change

set -euo pipefail
source "$(dirname "$(readlink -f "$0")")/lib/common.sh"

case ${1:-} in
  --dry-run) DRY_RUN=1 ;;
  -h|--help) sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
  '') ;;
  *) die "Unknown option: $1 (see --help)" ;;
esac

excludes=()
for pattern in "${SYNC_EXCLUDES[@]}"; do excludes+=(--exclude="$pattern"); done
rsync_flags=(-a --delete)
[ "$DRY_RUN" = 1 ] && rsync_flags+=(--dry-run --itemize-changes)

title "Hyprland dotfiles" "fetch"
printf '\n'
para "Copies your live configs into $DOTFILES_DIR"
section "Configs"
for dir in "${CONFIG_DIRS[@]}"; do
  if [ ! -d "$HOME/.config/$dir" ]; then
    warn "~/.config/$dir not found, skipped"
    continue
  fi
  mkdir -p "$DOTFILES_DIR/$dir"
  rsync "${rsync_flags[@]}" "${excludes[@]}" "$HOME/.config/$dir/" "$DOTFILES_DIR/$dir/"
  ok "$dir"
done

for entry in "${CONFIG_FILES[@]}"; do
  src=${entry#*:} dest=${entry%%:*}
  if [ ! -f "$HOME/$src" ]; then
    warn "~/$src not found, skipped"
    continue
  fi
  if [ "$DRY_RUN" = 1 ]; then
    clean_config "$dest" < "$HOME/$src" | cmp -s - "$DOTFILES_DIR/$dest" || info "would update $dest"
  else
    mkdir -p "$DOTFILES_DIR/$(dirname "$dest")"
    clean_config "$dest" < "$HOME/$src" > "$DOTFILES_DIR/$dest"
    ok "$(basename "$dest")"
  fi
done

if [ -f "$HOME/.zshrc" ]; then
  if [ "$DRY_RUN" = 1 ]; then
    cmp -s "$HOME/.zshrc" "$DOTFILES_DIR/.zshrc" || info "would update .zshrc"
  else
    cp "$HOME/.zshrc" "$DOTFILES_DIR/.zshrc"
    ok ".zshrc"
  fi
fi

printf '\n'
para "Review the changes with: git -C $DOTFILES_DIR status"
printf '\n'
