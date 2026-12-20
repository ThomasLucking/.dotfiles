#!/bin/bash
source "$CONFIG_DIR/colors.sh"
BATT=$(pmset -g batt)
PCT=$(grep -Eo '[0-9]+%' <<<"$BATT" | tr -d %)
[ -z "$PCT" ] && exit 0
if grep -q 'AC Power' <<<"$BATT"; then ICON=󰂄; COLOR=$GREEN
elif [ "$PCT" -gt 60 ]; then ICON=󰁹; COLOR=$GREEN
elif [ "$PCT" -gt 30 ]; then ICON=󰁾; COLOR=$YELLOW
elif [ "$PCT" -gt 15 ]; then ICON=󰁻; COLOR=$PEACH
else ICON=󰂃; COLOR=$RED; fi
sketchybar --set $NAME icon=$ICON icon.color=$COLOR label="${PCT}%"
