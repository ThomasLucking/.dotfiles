#!/bin/sh
# PreToolUse(Bash): block `gh pr create/edit` when the PR body carries Claude attribution.
cmd=$(jq -r '.tool_input.command // empty')
echo "$cmd" | grep -qE 'gh +pr +(create|edit)' || exit 0
pat='co-authored-by: .*(claude|anthropic)|generated with \[?claude code'
body_file=$(echo "$cmd" | grep -oE '(--body-file|-F)[ =]+[^ ]+' | head -1 | sed -E 's/^(--body-file|-F)[ =]+//; s/^["'\'']//; s/["'\'']$//')
if echo "$cmd" | grep -qiE "$pat" || { [ -f "$body_file" ] && grep -qiE "$pat" "$body_file"; }; then
  echo "Blocked: PR body contains a Claude attribution line (Co-Authored-By / Generated with Claude Code). Remove it and retry." >&2
  exit 2
fi
exit 0
