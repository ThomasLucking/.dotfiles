#!/bin/bash
# Claude Code statusline: repo | branch | S | U | A | model | context % | +/- lines | 5h | 7d
# Reads the statusline JSON Claude Code pipes to stdin.

input=$(cat)

cwd=$(echo "$input" | jq -r '.workspace.current_dir // .cwd')
pct=$(echo "$input" | jq -r '.context_window.used_percentage // 0')
pct=$(printf '%.1f' "$pct")
model=$(echo "$input" | jq -r '.model.display_name // empty')
added=0; removed=0
if git -C "$cwd" rev-parse --git-dir > /dev/null 2>&1; then
  read -r added removed < <(git -C "$cwd" --no-optional-locks diff HEAD --numstat 2>/dev/null | awk '$1!="-"{a+=$1;d+=$2} END{print a+0, d+0}')
fi

pct_color='01;33'
if [ "$(printf '%.0f' "$pct")" -ge 80 ]; then pct_color='01;31'; fi

fmt_reset() {
  local ts=$1 now diff h m
  [ -z "$ts" ] && return
  now=$(date +%s)
  diff=$((ts - now))
  if [ "$diff" -le 0 ]; then printf 'now'; return; fi
  h=$((diff / 3600)); m=$(((diff % 3600) / 60))
  if [ "$h" -ge 24 ]; then printf '%dd%dh' $((h / 24)) $((h % 24))
  elif [ "$h" -gt 0 ]; then printf '%dh%02dm' "$h" "$m"
  else printf '%dm' "$m"; fi
}

limits=""
h5=$(echo "$input" | jq -r '.rate_limits.five_hour.used_percentage // empty')
h5r=$(echo "$input" | jq -r '.rate_limits.five_hour.resets_at // empty')
d7=$(echo "$input" | jq -r '.rate_limits.seven_day.used_percentage // empty')
d7r=$(echo "$input" | jq -r '.rate_limits.seven_day.resets_at // empty')
if [ -n "$h5" ]; then limits=$(printf ' | 5h: \033[01;35m%.0f%%\033[00m \033[2m(%s)\033[00m' "$h5" "$(fmt_reset "$h5r")"); fi
if [ -n "$d7" ]; then limits="$limits$(printf ' | 7d: \033[01;35m%.0f%%\033[00m \033[2m(%s)\033[00m' "$d7" "$(fmt_reset "$d7r")")"; fi

extras=$(printf ' | \033[%sm%s%%\033[00m | \033[32m+%s\033[00m \033[31m-%s\033[00m' "$pct_color" "$pct" "$added" "$removed")
[ -n "$model" ] && model_part=$(printf ' | \033[01;34m%s\033[00m' "$model")

if git -C "$cwd" rev-parse --git-dir > /dev/null 2>&1; then
  repo_name=$(echo "$cwd" | sed "s|^$HOME/dev/||")
  branch=$(git -C "$cwd" --no-optional-locks rev-parse --abbrev-ref HEAD 2>/dev/null)
  staged=$(git -C "$cwd" --no-optional-locks diff --cached --name-only 2>/dev/null | wc -l | tr -d ' ')
  unstaged=$(git -C "$cwd" --no-optional-locks diff --name-only 2>/dev/null | wc -l | tr -d ' ')
  untracked=$(git -C "$cwd" --no-optional-locks ls-files --others --exclude-standard 2>/dev/null | wc -l | tr -d ' ')

  printf '\033[01;36m%s\033[00m | \033[01;32m%s\033[00m | S: \033[01;33m%s\033[00m | U: \033[01;33m%s\033[00m | A: \033[01;33m%s\033[00m' \
    "$repo_name" "$branch" "$staged" "$unstaged" "$untracked"
else
  printf '\033[01;36m%s\033[00m' "$cwd"
fi
printf '%b%b%b' "$model_part" "$extras" "$limits"
