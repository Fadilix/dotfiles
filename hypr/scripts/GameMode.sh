#!/bin/bash
# /* ---- 💫 https://github.com/Fadilix 💫 ---- */  ##
# Game Mode. Turning off all animations

notif="$HOME/.config/hypr/icons/bell.png"
SCRIPTSDIR="$HOME/.config/hypr/scripts"


HYPRGAMEMODE=$(hyprctl getoption animations:enabled | awk 'NR==1{print $2}')
if [ "$HYPRGAMEMODE" = 1 ] ; then
    hyprctl --batch "\
        keyword animations:enabled 0;\
        keyword decoration:drop_shadow 0;\
        keyword decoration:blur:passes 0;\
        keyword general:gaps_in 0;\
        keyword general:gaps_out 0;\
        keyword general:border_size 1;\
        keyword decoration:rounding 0"
    awww kill
    notify-send -e -u low -i "$notif" "gamemode enabled. All animations off"
    exit
else
	(awww-daemon --format xrgb >/dev/null 2>&1 &)
	sleep 0.3
	awww img "$HOME/Pictures/wallpapers/Downloaded/walls/current" >/dev/null 2>&1
    notify-send -e -u normal -i "$notif" "gamemode disabled. All animations normal"
    exit
fi
hyprctl reload
