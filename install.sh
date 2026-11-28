#!/usr/bin/env bash
# Installs this Hyprland setup: the packages it needs, then the configs.
# Your current configs are backed up first; restore.sh puts them back.
#
#   ./install.sh                 interactive install
#   ./install.sh --dry-run       show what would happen, change nothing
#   ./install.sh --yes           no questions, default answers
#   ./install.sh --skip-packages configs only
#   ./install.sh --with-zsh      also install .zshrc (oh-my-zsh, zoxide, fzf)
#   ./install.sh --with-kde-portal  KDE file dialogs in every app (about 50 KDE packages)

set -euo pipefail
source "$(dirname "$(readlink -f "$0")")/lib/common.sh"

SKIP_PACKAGES=0 WITH_ZSH=ask WITH_KDE_PORTAL=ask
for arg in "$@"; do
  case $arg in
    --dry-run) DRY_RUN=1 ;;
    --yes|-y) ASSUME_YES=1 ;;
    --skip-packages) SKIP_PACKAGES=1 ;;
    --with-zsh) WITH_ZSH=1 ;;
    --with-kde-portal) WITH_KDE_PORTAL=1 ;;
    -h|--help) sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) die "Unknown option: $arg (see --help)" ;;
  esac
done

# --- packages -----------------------------------------------------------------

ensure_yay() {
  command -v yay >/dev/null 2>&1 && return
  info "yay (the AUR helper) is not installed; installing it"
  local before=() tmp
  for p in git base-devel; do is_installed "$p" || before+=("$p"); done
  run sudo pacman -S --needed --noconfirm git base-devel
  tmp=$(mktemp -d)
  run git clone --depth 1 https://aur.archlinux.org/yay-bin.git "$tmp/yay-bin"
  if [ "$DRY_RUN" = 1 ]; then
    info "would run  makepkg -si (yay-bin)"
  else
    (cd "$tmp/yay-bin" && makepkg -si --noconfirm)
  fi
  rm -rf "$tmp"
  record_added yay-bin "${before[@]}"
}

# record_added PKG...: remembers packages this script installed, so restore.sh
# can offer to remove them. Packages you already had are never recorded.
record_added() {
  [ "$DRY_RUN" = 1 ] && return
  [ $# -gt 0 ] || return 0
  mkdir -p "$STATE_DIR"
  { cat "$ADDED_PACKAGES_FILE" 2>/dev/null || true; printf '%s\n' "$@"; } | sed '/^$/d' | sort -u > "$ADDED_PACKAGES_FILE.tmp"
  mv "$ADDED_PACKAGES_FILE.tmp" "$ADDED_PACKAGES_FILE"
}

install_packages() {
  local wanted=("$@") missing=() p
  for p in "${wanted[@]}"; do is_installed "$p" || missing+=("$p"); done
  if [ ${#missing[@]} -eq 0 ]; then
    ok "all ${#wanted[@]} packages already installed"
    return
  fi
  info "${#missing[@]} to install, $((${#wanted[@]} - ${#missing[@]})) already here"
  columns "${missing[@]}"
  run yay -S --needed --noconfirm "${missing[@]}"
  local added=()
  for p in "${missing[@]}"; do
    if [ "$DRY_RUN" = 1 ] || is_installed "$p"; then added+=("$p"); else warn "$p did not install"; fi
  done
  record_added "${added[@]}"
  if [ "$DRY_RUN" = 1 ]; then info "would install ${#added[@]} packages"; else ok "installed ${#added[@]} packages"; fi
}

check_system_services() {
  is_installed pipewire-pulse || warn "pipewire-pulse is missing: volume keys and the volume slider need it (sudo pacman -S pipewire-pulse)"
  is_installed networkmanager || warn "NetworkManager is missing: the network tile needs it"
  systemctl is-enabled NetworkManager >/dev/null 2>&1 || info "NetworkManager is not enabled: sudo systemctl enable --now NetworkManager"
  systemctl is-enabled bluetooth >/dev/null 2>&1 || info "Bluetooth is not enabled: sudo systemctl enable --now bluetooth"
}

# --- configs ------------------------------------------------------------------

copy_configs() {
  local excludes=() pattern dir
  for pattern in "${SYNC_EXCLUDES[@]}"; do excludes+=(--exclude="$pattern"); done
  for dir in "${CONFIG_DIRS[@]}"; do
    [ -d "$DOTFILES_DIR/$dir" ] || { warn "$dir is missing from the repo, skipped"; continue; }
    run mkdir -p "$HOME/.config/$dir"
    # --delete removes files that are not in the repo, except the
    # machine-specific ones listed in SYNC_EXCLUDES.
    run rsync -a --delete "${excludes[@]}" "$DOTFILES_DIR/$dir/" "$HOME/.config/$dir/"
    ok "$dir"
  done
  local entry src dest
  for entry in "${CONFIG_FILES[@]}"; do
    src=${entry%%:*} dest=${entry#*:}
    [ -f "$DOTFILES_DIR/$src" ] || { warn "$src is missing from the repo, skipped"; continue; }
    run mkdir -p "$HOME/$(dirname "$dest")"
    run cp "$DOTFILES_DIR/$src" "$HOME/$dest"
    ok "$(basename "$dest")"
  done
  run find "$HOME/.config/hypr" "$HOME/.config/quickshell" "$HOME/.config/themes" -type f \( -name '*.sh' -o -name theme -o -name latto \) -exec chmod +x {} +
}

link_commands() {
  run mkdir -p "$HOME/.local/bin"
  run ln -sfn "$HOME/.config/themes/theme" "$HOME/.local/bin/theme"
  # The latto launcher finds its config through this marker file.
  if [ "$DRY_RUN" = 1 ]; then
    info "would mark ~/.config/quickshell/latto as latto's install"
  else
    printf '%s\n' "$HOME/.config/quickshell/latto/latto-island" > "$HOME/.config/quickshell/latto/.latto-install-source"
  fi
  run ln -sfn "$HOME/.config/quickshell/latto/latto-island/bin/latto" "$HOME/.local/bin/latto"
  ok "theme and latto commands in ~/.local/bin"
  case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) warn "~/.local/bin is not in your PATH; add it so 'theme' and 'latto' work in a terminal" ;; esac
}

make_folders() {
  run mkdir -p "$HOME/Pictures/wallpapers/Downloaded/walls" "$HOME/Pictures/Screenshots"
  ok "~/Pictures/wallpapers/Downloaded/walls (put wallpapers here) and ~/Pictures/Screenshots"
}

apply_theme() {
  local name=glass
  if [ -x "$HOME/.config/themes/theme" ] && [ -f "$HOME/.config/themes/current.json" ]; then
    name=$("$HOME/.config/themes/theme" current 2>/dev/null || echo glass)
  fi
  # The Wallpaper theme needs pywal colors, which only exist once a wallpaper was picked.
  [ "$name" = wallpaper ] && [ ! -f "$HOME/.cache/wal/colors.json" ] && name=glass
  if [ "$DRY_RUN" = 1 ]; then
    info "would apply the $name theme"
  else
    THEME_NO_REOPEN=1 "$HOME/.config/themes/theme" set "$name" >/dev/null
    ok "$name theme applied"
  fi
}

install_zsh() {
  install_packages "${PACKAGES_ZSH[@]}"
  if [ ! -d "$HOME/.oh-my-zsh" ]; then
    run git clone --depth 1 https://github.com/ohmyzsh/ohmyzsh.git "$HOME/.oh-my-zsh"
  fi
  run cp "$DOTFILES_DIR/.zshrc" "$HOME/.zshrc"
  ok ".zshrc installed (change your shell with: chsh -s /usr/bin/zsh)"
}

# --- main ---------------------------------------------------------------------

main() {
  require_arch
  title "Hyprland dotfiles" "install"
  [ "$DRY_RUN" = 1 ] && { printf '\n'; warn "Dry run. Nothing will be changed."; }
  printf '\n'
  para "Installs the packages this desktop needs, backs up your current"
  para "configs, then puts these in ~/.config (plus Dolphin's settings):"
  printf '\n'
  columns "${CONFIG_DIRS[@]}"
  printf '\n'
  para "Backups go to $BACKUP_ROOT. Run ./restore.sh to undo."
  confirm "Continue?" y || { info "Nothing changed."; exit 0; }

  if [ "$WITH_KDE_PORTAL" = ask ]; then
    confirm "Use KDE file dialogs everywhere (installs about 50 KDE packages)?" n && WITH_KDE_PORTAL=1 || WITH_KDE_PORTAL=0
  fi
  if [ "$WITH_ZSH" = ask ]; then
    confirm "Also install the zsh setup (.zshrc, oh-my-zsh, zoxide, fzf)? It replaces your .zshrc." n && WITH_ZSH=1 || WITH_ZSH=0
  fi

  if [ "$SKIP_PACKAGES" = 0 ]; then
    section "Packages"
    ensure_yay
    install_packages "${PACKAGES_DESKTOP[@]}" "${PACKAGES_LOOK[@]}" "${PACKAGES_TOOLS[@]}" "${PACKAGES_APPS[@]}"
    [ "$WITH_KDE_PORTAL" = 1 ] && install_packages "${PACKAGES_KDE_PORTAL[@]}"
    check_system_services
  fi

  section "Backup"
  local backup
  backup=$(make_backup pre-install)
  if [ -z "$(original_backup)" ]; then
    # The first backup is the one restore.sh goes back to by default.
    [ "$DRY_RUN" = 1 ] || { mkdir -p "$STATE_DIR"; printf '%s\n' "$backup" > "$ORIGINAL_BACKUP_FILE"; }
    ok "your original configs: $backup"
  else
    ok "current configs: $backup"
  fi

  section "Configs"
  copy_configs
  link_commands
  make_folders
  [ "$WITH_ZSH" = 1 ] && install_zsh
  apply_theme

  section "Done"
  if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && [ "$DRY_RUN" = 0 ]; then
    hyprctl reload >/dev/null 2>&1 && ok "Hyprland reloaded"
    "$HOME/.config/hypr/scripts/Refresh.sh" >/dev/null 2>&1 && ok "panels restarted"
  else
    info "Log in to Hyprland to start using it."
  fi
  printf '\n'
  para "Super+F1      every keybind"
  para "Super+D       app launcher"
  para "Super+Shift+T themes"
  para "Super+W       wallpapers"
  printf '\n'
  para "Not happy with it? ./restore.sh brings back your previous setup."
  printf '\n'
}

main
