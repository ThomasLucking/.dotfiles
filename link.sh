#!/bin/sh
# Link this user's home into the shared checkouts. Safe to re-run.
# Contract: .wayfinder/two-user-sync/SPEC.md (Phase 3). Tests: tests/link_test.sh
set -eu
DOTFILES=${DOTFILES:-/Users/Shared/dotfiles}
AGENTS=${AGENTS:-/Users/Shared/agents}
AGENT_SKILLS=${AGENT_SKILLS:-/Users/Shared/agent-skills}
for d in "$DOTFILES" "$AGENTS" "$AGENT_SKILLS"; do
  [ -d "$d" ] || { echo "missing shared checkout: $d" >&2; exit 1; }
done

# Whole-folder (or single top-level file) links into ~/.config
CONFIG_ITEMS="aerospace atuin btop gh-dash helix jj kitty mole neofetch rex sketchybar starship.toml zed zellij"
BACKUP="$HOME/.config-backup-$(date +%Y-%m-%d-%H%M%S)"

link() { # link <source> <target>: point target at source; move a real file/folder in the way to $BACKUP
  [ -e "$1" ] || return 0
  mkdir -p "$(dirname "$2")"
  if [ -e "$2" ] && [ ! -L "$2" ]; then
    rel=${2#"$HOME"/}
    dest="$BACKUP/$rel"; n=1
    while [ -e "$dest" ] || [ -L "$dest" ]; do dest="$BACKUP/$rel.$n"; n=$((n+1)); done
    mkdir -p "$(dirname "$dest")"
    mv "$2" "$dest"
    echo "moved ~/$rel -> $dest"
  fi
  ln -sfn "$1" "$2"
}

real_dir() { # make <dir> a real folder; a link into some other checkout is replaced, never written through
  if [ -L "$1" ]; then rm "$1"; echo "replaced link ~/${1#"$HOME"/} with a real folder"; fi
  mkdir -p "$1"
}

link_each() { # link_each <source dir> <target dir> <glob>: link each match, target stays a real folder
  [ -d "$1" ] || return 0
  real_dir "$2"
  for f in "$1"/$3; do
    if [ -e "$f" ]; then link "$f" "$2/$(basename "$f")"; fi
  done
}

for item in $CONFIG_ITEMS; do link "$DOTFILES/$item" "$HOME/.config/$item"; done

# fish: per file (*.fish only, never fish_variables), so conf.d can also hold this user's own files
link_each "$DOTFILES/fish" "$HOME/.config/fish" '*.fish'
for d in completions conf.d functions; do link_each "$DOTFILES/fish/$d" "$HOME/.config/fish/$d" '*.fish'; done

# herdr: keeps its running state (sockets, session.json, logs) next to the config
real_dir "$HOME/.config/herdr"
link "$DOTFILES/herdr/config.toml" "$HOME/.config/herdr/config.toml"

# gh: config only; hosts.yml (account) stays per user
real_dir "$HOME/.config/gh"
link "$DOTFILES/gh/config.yml" "$HOME/.config/gh/config.yml"

# Claude Code. ~/.claude may itself be a link to the user's real Claude folder (memory, plugins,
# history): keep it and work inside it. Each link points straight at a real file (one hop).
[ -e "$HOME/.claude" ] || mkdir -p "$HOME/.claude"
CLAUDE=$(cd "$HOME/.claude" && pwd -P)
link "$DOTFILES/claude/settings.json" "$CLAUDE/settings.json"
for f in "$DOTFILES"/claude/statusline*.sh; do link "$f" "$CLAUDE/$(basename "$f")"; done
link_each "$DOTFILES/claude/hooks" "$CLAUDE/hooks" '*'
for f in rules SKILLS.md SKILLS-ROUTING.md; do link "$AGENTS/$f" "$CLAUDE/$f"; done

# Skills: third-party (npx skills) < dotfiles < agents repo; later wins on a name clash.
# A skill that is itself a link is linked to its resolved folder, so every skill link is one hop.
real_dir "$CLAUDE/skills"
for src in "$AGENT_SKILLS" "$DOTFILES/claude/skills" "$AGENTS"; do
  for e in "$src"/*; do
    [ -f "$e/SKILL.md" ] || continue
    link "$(cd "$e" && pwd -P)" "$CLAUDE/skills/$(basename "$e")"
  done
done
mkdir -p "$HOME/.agents"
link "$AGENT_SKILLS" "$HOME/.agents/skills"

# CLAUDE.md: a real per-user file importing the shared one (Claude won't edit through a link)
if [ -L "$CLAUDE/CLAUDE.md" ]; then rm "$CLAUDE/CLAUDE.md"; fi
if [ ! -e "$CLAUDE/CLAUDE.md" ]; then
  printf '@%s\n\n# Personal additions for this user go below.\n' "$AGENTS/global-CLAUDE.md" > "$CLAUDE/CLAUDE.md"
  echo "wrote ~/.claude/CLAUDE.md (imports $AGENTS/global-CLAUDE.md)"
fi
