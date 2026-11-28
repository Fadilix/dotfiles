#!/bin/bash
# Restart the Quickshell panels and the latto bar (Super+Alt+R).

pkill -x quickshell
sleep 0.3
setsid -f quickshell --no-duplicate >/dev/null 2>&1
"$HOME/.local/bin/latto" restart >/dev/null 2>&1

exit 0
