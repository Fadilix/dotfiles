#!/usr/bin/env bash
# Shared settings and helpers for install.sh, backup.sh, restore.sh and
# fetch_latest_config.sh. Edit the lists here, not in the scripts.

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BACKUP_ROOT="${DOTFILES_BACKUP_ROOT:-$HOME/.dotfiles-backups}"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/hyprland-dotfiles"
ADDED_PACKAGES_FILE="$STATE_DIR/added-packages"
ORIGINAL_BACKUP_FILE="$STATE_DIR/original-backup"

# Repo folders installed to ~/.config/<name>.
CONFIG_DIRS=(hypr quickshell themes qt6ct xdg-desktop-portal pypr kitty nvim tmux yazi cava)

# Single config files: repo path, then where it goes under $HOME.
CONFIG_FILES=(
  "dolphin/dolphinrc:.config/dolphinrc"
)

# clean_config REPO_PATH: drops what the theme command or the app rewrites on
# its own (Dolphin's view colors and timestamp), so the repo copy stays stable.
clean_config() {
  case $1 in
    dolphin/dolphinrc)
      awk '
        /^\[/ { skip = ($0 == "[Colors:View]") }
        skip || /^ViewPropsTimestamp=/ { next }
        { print }
      ' | cat -s ;;
    *) cat ;;
  esac
}

# Everything install.sh can write, relative to $HOME. Backups and restores
# cover exactly this list, so a restore puts every one of these paths back
# the way it was, and removes the ones that did not exist before.
MANAGED_PATHS=()
for _dir in "${CONFIG_DIRS[@]}"; do MANAGED_PATHS+=(".config/$_dir"); done
unset _dir
MANAGED_PATHS+=(
  .config/Kvantum                      # written by the theme command
  .config/kdeglobals                   # written by the theme command
  .config/dolphinrc                    # written by the theme command
  .local/share/icons/Papirus-Dark-Glass # folder colors from the theme command
  .local/bin/theme
  .local/bin/latto
  .zshrc                               # only replaced with --with-zsh
)

# Machine-specific files: never copied into the repo, never overwritten or
# deleted on this machine by an install.
SYNC_EXCLUDES=(
  '*.bak*' '*.tgz' 'assets/' '*usage*.json' 'app_frecency.json' 'qml_color.json'
  'current.json' 'latto-island/demo/' 'latto-island/bin/latto-agent' '.latto-install-*'
  '.initial_startup_done' 'active_monitor_profile.lua' 'active_animations.lua'
  'touchpad.status' 'node_modules/' '/plugins/tmux-*'
)

# Packages needed to run this Hyprland setup, and nothing else.
PACKAGES_DESKTOP=(
  hyprland xdg-desktop-portal-hyprland hypridle hyprlock hyprsunset hyprpicker
  quickshell awww polkit-gnome python python-pywal pyprland rsync
)
PACKAGES_LOOK=(
  qt6ct kvantum papirus-icon-theme bibata-cursor-theme-bin
  ttf-jetbrains-mono noto-fonts noto-fonts-emoji
)
PACKAGES_TOOLS=(
  kitty dolphin grim slurp swappy wl-clipboard cliphist brightnessctl playerctl
  pamixer libpulse wireplumber network-manager-applet bluez bluez-utils blueman
  pavucontrol jq libnotify imagemagick libvips libqalculate lm_sensors curl
)
PACKAGES_APPS=(neovim tmux yazi cava git ripgrep fd unzip)
PACKAGES_ZSH=(zsh zoxide fzf)
PACKAGES_KDE_PORTAL=(xdg-desktop-portal-kde)

# --- output -------------------------------------------------------------------

if [ -t 1 ] && [ "${TERM:-}" != dumb ] && [ -z "${NO_COLOR:-}" ]; then
  BOLD=$'\033[1m' DIM=$'\033[2m' RED=$'\033[31m' GREEN=$'\033[32m'
  YELLOW=$'\033[33m' ACCENT=$'\033[35m' RESET=$'\033[0m'
else
  BOLD='' DIM='' RED='' GREEN='' YELLOW='' ACCENT='' RESET=''
fi

# Paths are shown with ~ instead of the full home folder.
tilde() { printf '%s' "${1//$HOME/\~}"; }

# title "Hyprland dotfiles" "install": name on the left, task on the right.
title() {
  local name=$1 task=${2:-} width=58
  printf '\n  %s%s%s%*s%s\n' "$BOLD" "$name" "$RESET" $((width - ${#name})) "$DIM$task" "$RESET"
  printf '  %s%s%s\n' "$DIM" "$(printf '%*s' "$width" '' | tr ' ' '-')" "$RESET"
}

# section "Packages": numbered step heading, 01, 02, ...
STEP=0
section() {
  STEP=$((STEP + 1))
  printf '\n  %s%02d%s  %s%s%s\n' "$ACCENT" "$STEP" "$RESET" "$BOLD" "$1" "$RESET"
}

ok()   { printf '      %s+%s  %s\n' "$GREEN" "$RESET" "$(tilde "$1")"; }
info() { printf '         %s%s%s\n' "$DIM" "$(tilde "$1")" "$RESET"; }
warn() { printf '      %s!%s  %s\n' "$YELLOW" "$RESET" "$(tilde "$1")"; }
fail() { printf '      %sx%s  %s\n' "$RED" "$RESET" "$(tilde "$1")" >&2; }
die()  { printf '\n'; fail "$1"; printf '\n'; exit 1; }
para() { printf '  %s\n' "$(tilde "$1")"; }

# columns NAME...: names in three aligned, dimmed columns.
columns() {
  local i=0 name
  for name in "$@"; do
    [ $((i % 3)) -eq 0 ] && printf '         '
    printf '%s%-30s%s' "$DIM" "$name" "$RESET"
    i=$((i + 1))
    [ $((i % 3)) -eq 0 ] && printf '\n'
  done
  [ $((i % 3)) -eq 0 ] || printf '\n'
}

# run CMD...: runs it, or only prints it when DRY_RUN=1.
DRY_RUN=${DRY_RUN:-0}
run() {
  if [ "$DRY_RUN" = 1 ]; then
    printf '         %swould run  %s%s\n' "$DIM" "$(tilde "$*")" "$RESET"
  else
    "$@"
  fi
}

# confirm "Question?" [default y|n]. ASSUME_YES=1 answers the default.
ASSUME_YES=${ASSUME_YES:-0}
confirm() {
  local question=$1 default=${2:-n} hint answer
  [ "$default" = y ] && hint='[Y/n]' || hint='[y/N]'
  if [ "$ASSUME_YES" = 1 ]; then
    [ "$default" = y ]
    return
  fi
  printf '\n      %s?%s  %s %s%s%s ' "$ACCENT" "$RESET" "$question" "$DIM" "$hint" "$RESET"
  read -r answer
  answer=${answer:-$default}
  [[ $answer =~ ^[Yy] ]]
}

require_arch() {
  [ "$EUID" -ne 0 ] || die "Run this as your normal user, not root. It asks for sudo when needed."
  command -v pacman >/dev/null 2>&1 || die "This setup is for Arch Linux (pacman not found)."
}

is_installed() { pacman -Qq "$1" >/dev/null 2>&1; }

# --- backups -----------------------------------------------------------------

# make_backup REASON: copies every managed path into a new dated folder and
# prints that folder's path. Paths that do not exist are recorded as absent,
# so a restore removes them.
make_backup() {
  local reason=$1 stamp dest path
  stamp=$(date +%Y-%m-%d_%H-%M-%S)
  dest="$BACKUP_ROOT/$stamp"
  [ -e "$dest" ] && dest="$dest-$$"
  if [ "$DRY_RUN" = 1 ]; then
    printf '%s\n' "$dest"
    return
  fi
  mkdir -p "$dest/files"
  {
    printf 'date\t%s\n' "$(date '+%Y-%m-%d %H:%M:%S')"
    printf 'reason\t%s\n' "$reason"
  } > "$dest/info"
  : > "$dest/manifest"
  for path in "${MANAGED_PATHS[@]}"; do
    if [ -e "$HOME/$path" ] || [ -L "$HOME/$path" ]; then
      mkdir -p "$dest/files/$(dirname "$path")"
      cp -a "$HOME/$path" "$dest/files/$path"
      printf 'present\t%s\n' "$path" >> "$dest/manifest"
    else
      printf 'absent\t%s\n' "$path" >> "$dest/manifest"
    fi
  done
  printf '%s\n' "$dest"
}

backup_reason() { awk -F'\t' '$1=="reason"{print $2}' "$1/info" 2>/dev/null; }
backup_date()   { awk -F'\t' '$1=="date"{print $2}' "$1/info" 2>/dev/null; }
original_backup() { [ -f "$ORIGINAL_BACKUP_FILE" ] && cat "$ORIGINAL_BACKUP_FILE"; }

# Lists backup folders, oldest first.
list_backups() {
  local dir
  for dir in "$BACKUP_ROOT"/*/; do
    [ -f "${dir}manifest" ] && printf '%s\n' "${dir%/}"
  done
}
