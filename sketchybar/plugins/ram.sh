#!/bin/bash
FREE=$(memory_pressure -Q | awk '/free percentage/ {print $5}' | tr -d %)
sketchybar --set $NAME label="$((100 - FREE))%"
