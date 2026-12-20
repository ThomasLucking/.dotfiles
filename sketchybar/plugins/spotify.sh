#!/bin/bash
# INFO is only set on spotify_change; on startup ask Spotify directly
if [ "$SENDER" = "spotify_change" ]; then
  STATE=$(jq -r '.["Player State"]' <<<"$INFO")
  TRACK=$(jq -r '.Name' <<<"$INFO"); ARTIST=$(jq -r '.Artist' <<<"$INFO")
elif pgrep -xq Spotify; then
  STATE=$(osascript -e 'tell application "Spotify" to player state as string')
  TRACK=$(osascript -e 'tell application "Spotify" to name of current track')
  ARTIST=$(osascript -e 'tell application "Spotify" to artist of current track')
fi
if [ "$STATE" = "Playing" ] || [ "$STATE" = "playing" ]; then
  sketchybar --set $NAME drawing=on label="$ARTIST – $TRACK"
else
  sketchybar --set $NAME drawing=off
fi
