# Hyprland dotfiles

A keyboard-first Hyprland desktop on Arch Linux. Every panel is written in
[Quickshell](https://quickshell.org): the app launcher, wallpaper picker, theme
picker, clipboard, emoji picker and keybind cheat sheet all share one dark glass
style, and one command recolors the whole desktop, Dolphin included.

![Desktop with floating kitty windows](./screenshots/desktop.png)

## Screenshots

| | |
|---|---|
| ![App launcher](./screenshots/launcher.png) | ![btop, yazi and Neovim in tmux](./screenshots/workspace.png) |
| App launcher (`Super+D`) | Floating windows: btop, yazi and Neovim in tmux |
| ![Wallpaper picker](./screenshots/wallpapers.png) | ![Theme picker](./screenshots/themes.png) |
| Wallpaper picker (`Super+W`) | Theme picker (`Super+Shift+T`) |
| ![Top bar and control panel](./screenshots/island.png) | ![Keybind cheat sheet](./screenshots/keybinds.png) |
| Top bar with its control panel open | Keybind cheat sheet (`Super+F1`) |
| ![Dolphin](./screenshots/dolphin.png) | ![Nord, Gruvbox and Rose Pine](./screenshots/themes-compare.png) |
| Dolphin with the matching theme | The launcher in Nord, Gruvbox and Rose Pine |

## What is included

- **Hyprland**: configuration written in Lua (`hypr/lua/`), master layout,
  window rules, and keybinds with descriptions that feed the cheat sheet.
- **Quickshell panels** (`quickshell/`): app launcher with fuzzy search and
  frecency, wallpaper picker, theme picker, clipboard history, emoji picker, web
  search, power menu, monitor layout and keybind cheat sheet. Lists scroll with
  momentum like a web page.
- **Top bar** (`quickshell/latto/`): workspaces, keep awake, notifications,
  network, Bluetooth, volume, battery and clock, with an island in the middle
  for media, agent activity, notifications and quick controls.
- **Theme system** (`themes/`): seven themes that recolor Quickshell, the
  top bar, Dolphin and other Qt apps (through Kvantum and qt6ct) and the folder
  icons.
- **Dolphin** as the file manager, with floating, centered dialogs. File pickers
  use the KDE dialog through the desktop portal once `xdg-desktop-portal-kde`
  is installed.
- **Kitty**, **Neovim** (LazyVim), **tmux**, **cava** and **yazi**
  configurations.

## Keybinds

The full list is one keypress away: `Super+F1` opens a searchable cheat sheet
built from the live Hyprland binds. The ones used most:

| Keys | Action |
|---|---|
| `Super+D` | App launcher. Type `>` to run a command, `=` to calculate, `?` to search the web |
| `Super+W` | Wallpaper picker |
| `Super+Shift+T` | Theme picker |
| `Super+V` | Clipboard history |
| `Super+M` | Emoji picker |
| `Alt+Space` | Web search |
| `Super+F1` | Keybind cheat sheet |
| `Ctrl+Alt+P` | Power menu |
| `Super+B`, `Super+C`, `Super+E`, `Super+O`, `Super+K` | Browser, VS Code, Dolphin, Obsidian, terminal: focus the open window or start one. Add `Ctrl` for a new window |
| `Super+S` | Move the focused window to the main slot |
| `Super+$` and `Super+^` | Rotate the tiled windows forward and back |
| `Super+Shift+S` | Screenshot of an area, then edit it |

The rotate keys are bound to the physical keys next to Enter, so they work on
AZERTY and QWERTY keyboards alike.

## Themes

Open the picker with `Super+Shift+T`, or use the `theme` command:

```sh
theme list            # the current theme is marked with *
theme set nord        # glass, catppuccin-mocha, gruvbox, nord, rose-pine, tokyo-night, wallpaper
```

- Quickshell and the top bar change color immediately. Open Dolphin windows
  close and reopen in place, in the same folder, because Qt apps only read their
  colors at startup.
- `wallpaper` takes its colors from the current wallpaper and follows it when
  the wallpaper changes.
- Fonts, kitty and Neovim are never changed.
- Each theme is a small JSON file in `themes/themes/`. Copy one and edit the
  colors to make your own.

## Installation

Requirements: Arch Linux with Hyprland, Quickshell, Kvantum, qt6ct and the
Papirus icon theme. The base setup comes from
[JaKooLit's Arch-Hyprland](https://github.com/JaKooLit/Arch-Hyprland).

```bash
git clone https://github.com/Fadilix/dotfiles
cd dotfiles
chmod +x install.sh restore.sh
./install.sh
```

`install.sh` backs up your current configuration to `~/backup`, copies these
folders into `~/.config`, puts the `theme` command on your `PATH` and applies
the Glass theme. To go back to your previous configuration:

```bash
./restore.sh
```

Then reload Hyprland with `hyprctl reload` or log out and back in.

The top bar is based on latto. Install latto first, then these files bring back
the customized version. Its demo video and compiled agent are not included in
this repository.

To copy your current `~/.config` back into the repository, run
`./fetch_latest_config.sh`. It skips backups, caches and wallpapers.

### Sharper fonts

```bash
./font_smoothing.sh
```

## Tips

### Remap the Copilot key to Ctrl

Install [keyd](https://github.com/rvaiya/keyd):

```bash
yay -S keyd
```

Create `/etc/keyd/default.conf`:

```ini
[ids]
*

[main]
# The Copilot key sends Shift+Meta+F23: map it to the right Ctrl
leftshift+leftmeta+f23 = rightcontrol
```

Then enable it:

```bash
sudo systemctl enable --now keyd
sudo keyd reload
```

### Keep the power button from shutting down immediately

1. In `/etc/systemd/logind.conf`, uncomment `#HandlePowerKey=poweroff` and set
   it to `ignore`.
2. Restart the login service with `sudo systemctl restart systemd-logind.service`,
   or reboot.

### Touchpad: ignore it while typing

See [`libinput/README.md`](libinput/README.md) for the setup, how to check it
works, and how to remove it.

## Troubleshooting

- **A panel does not open**: check `qs log -p ~/.config/quickshell`. Quickshell
  keeps the last working configuration running when a file has an error.
- **Dolphin keeps its old colors**: close it and open it again; Qt apps read
  their theme at startup.
- **Scripts do nothing**: make sure they are executable with `chmod +x`.

For anything else, open an [issue](https://github.com/Fadilix/dotfiles/issues).

## Credits

- [JaKooLit](https://github.com/JaKooLit), for the original configuration this
  one grew from.
- The Hyprland and Quickshell projects.
- Catppuccin, Gruvbox, Nord, Rose Pine and Tokyo Night, for their palettes.
