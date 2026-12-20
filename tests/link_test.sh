#!/bin/sh
# Black-box tests for link.sh: run it against a fake HOME and fake shared checkouts.
# Usage: sh tests/link_test.sh
set -u
ROOT=$(cd "$(dirname "$0")/.." && pwd)
FAILS=0

setup() {
  T=$(cd "$(mktemp -d)" && pwd -P)
  export HOME="$T/home" DOTFILES="$T/dotfiles" AGENTS="$T/agents" AGENT_SKILLS="$T/agent-skills"
  mkdir -p "$HOME/.config" "$DOTFILES/helix" "$DOTFILES/fish/functions" "$DOTFILES/fish/conf.d" \
           "$DOTFILES/gh" "$DOTFILES/claude/hooks" "$DOTFILES/claude/skills/myskill" \
           "$AGENTS/rules" "$AGENTS/agentskill" "$AGENT_SKILLS"
  echo 'theme = "x"' > "$DOTFILES/helix/config.toml"
  echo '# shared' > "$DOTFILES/fish/config.fish"
  echo 'function f; end' > "$DOTFILES/fish/functions/f.fish"
  echo '# shared conf' > "$DOTFILES/fish/conf.d/shared.fish"
  echo 'version: 1' > "$DOTFILES/gh/config.yml"
  mkdir -p "$DOTFILES/herdr"; echo 'x = 1' > "$DOTFILES/herdr/config.toml"
  echo '{}' > "$DOTFILES/claude/settings.json"
  echo 'echo hi' > "$DOTFILES/claude/hooks/h.sh"
  echo 'echo s' > "$DOTFILES/claude/statusline.sh"
  echo '# skill' > "$DOTFILES/claude/skills/myskill/SKILL.md"
  echo '# global' > "$AGENTS/global-CLAUDE.md"
  echo '# skills' > "$AGENTS/SKILLS.md"
  echo '# routing' > "$AGENTS/SKILLS-ROUTING.md"
  echo '# a' > "$AGENTS/agentskill/SKILL.md"
}
run() { sh "$ROOT/link.sh" > "$T/out" 2>&1; RC=$?; }
trap 'rm -rf "${T:-}"' EXIT
ok()   { if eval "$1"; then :; else echo "FAIL [$CASE]: $1"; FAILS=$((FAILS+1)); fi; }
link_to() { [ -L "$1" ] && [ "$(readlink "$1")" = "$2" ]; }

CASE="links a whole app folder into ~/.config"
setup; run
ok 'link_to "$HOME/.config/helix" "$DOTFILES/helix"'

CASE="moves a real folder in the way to ~/.config-backup-<date>/ and reports it"
setup; mkdir -p "$HOME/.config/helix"; echo mine > "$HOME/.config/helix/config.toml"; run
ok 'link_to "$HOME/.config/helix" "$DOTFILES/helix"'
ok '[ "$(cat "$HOME"/.config-backup-*/.config/helix/config.toml)" = mine ]'
ok 'grep -q "helix" "$T/out"'

CASE="re-running changes nothing and moves nothing"
setup; run; run
ok 'link_to "$HOME/.config/helix" "$DOTFILES/helix"'
ok '[ ! -s "$T/out" ]'
ok '[ ! -e "$DOTFILES/helix/helix" ]'

CASE="fish: shared files linked one by one, personal conf.d files untouched"
setup; mkdir -p "$HOME/.config/fish/conf.d"; echo mine > "$HOME/.config/fish/conf.d/personal.fish"; run
ok '[ -d "$HOME/.config/fish" ] && [ ! -L "$HOME/.config/fish" ]'
ok 'link_to "$HOME/.config/fish/config.fish" "$DOTFILES/fish/config.fish"'
ok 'link_to "$HOME/.config/fish/functions/f.fish" "$DOTFILES/fish/functions/f.fish"'
ok 'link_to "$HOME/.config/fish/conf.d/shared.fish" "$DOTFILES/fish/conf.d/shared.fish"'
ok '[ "$(cat "$HOME/.config/fish/conf.d/personal.fish")" = mine ] && [ ! -L "$HOME/.config/fish/conf.d/personal.fish" ]'
ok 'link_to "$HOME/.config/gh/config.yml" "$DOTFILES/gh/config.yml"'

CASE="a per-file folder that is itself a link to an old clone becomes a real folder; old clone untouched"
setup; mkdir -p "$T/oldclone/fish"; echo old > "$T/oldclone/fish/config.fish"
ln -s "$T/oldclone/fish" "$HOME/.config/fish"; run
ok '[ -d "$HOME/.config/fish" ] && [ ! -L "$HOME/.config/fish" ]'
ok 'link_to "$HOME/.config/fish/config.fish" "$DOTFILES/fish/config.fish"'
ok '[ "$(cat "$T/oldclone/fish/config.fish")" = old ] && [ ! -L "$T/oldclone/fish/config.fish" ]'

CASE="claude: settings/hooks/statusline/skills linked one hop; agents files and skills linked; agent-skills shared"
setup; mkdir -p "$AGENT_SKILLS/thirdparty"; echo '# t' > "$AGENT_SKILLS/thirdparty/SKILL.md"; run
ok 'link_to "$HOME/.claude/settings.json" "$DOTFILES/claude/settings.json"'
ok 'link_to "$HOME/.claude/hooks/h.sh" "$DOTFILES/claude/hooks/h.sh"'
ok 'link_to "$HOME/.claude/statusline.sh" "$DOTFILES/claude/statusline.sh"'
ok 'link_to "$HOME/.claude/skills/myskill" "$DOTFILES/claude/skills/myskill"'
ok 'link_to "$HOME/.claude/skills/agentskill" "$AGENTS/agentskill"'
ok 'link_to "$HOME/.claude/skills/thirdparty" "$AGENT_SKILLS/thirdparty"'
ok 'link_to "$HOME/.claude/rules" "$AGENTS/rules"'
ok 'link_to "$HOME/.claude/SKILLS.md" "$AGENTS/SKILLS.md"'
ok 'link_to "$HOME/.claude/SKILLS-ROUTING.md" "$AGENTS/SKILLS-ROUTING.md"'
ok 'link_to "$HOME/.agents/skills" "$AGENT_SKILLS"'

CASE="CLAUDE.md is a real file importing the shared one, and is never overwritten"
setup; run
ok '[ -f "$HOME/.claude/CLAUDE.md" ] && [ ! -L "$HOME/.claude/CLAUDE.md" ]'
ok 'grep -qx "@$AGENTS/global-CLAUDE.md" "$HOME/.claude/CLAUDE.md"'
setup; mkdir -p "$HOME/.claude"; echo personal > "$HOME/.claude/CLAUDE.md"; run
ok '[ "$(cat "$HOME/.claude/CLAUDE.md")" = personal ]'

CASE="CLAUDE.md that is a link (old setup) becomes the real import file"
setup; mkdir -p "$HOME/.claude"; ln -s "$AGENTS/global-CLAUDE.md" "$HOME/.claude/CLAUDE.md"; run
ok '[ ! -L "$HOME/.claude/CLAUDE.md" ] && grep -qx "@$AGENTS/global-CLAUDE.md" "$HOME/.claude/CLAUDE.md"'
ok '[ "$(cat "$AGENTS/global-CLAUDE.md")" = "# global" ]'

CASE="fish: untracked state like fish_variables is never linked"
setup; echo "SETUVAR x" > "$DOTFILES/fish/fish_variables"; run
ok '[ ! -e "$HOME/.config/fish/fish_variables" ]'

CASE="a second backup on the same day never nests inside or overwrites the first"
setup; mkdir -p "$HOME/.config/helix"; echo first > "$HOME/.config/helix/config.toml"; run
rm "$HOME/.config/helix"; mkdir -p "$HOME/.config/helix"; echo second > "$HOME/.config/helix/config.toml"; run
ok '[ "$(cat "$HOME"/.config-backup-*/.config/helix*/config.toml | sort | tr "\n" " ")" = "first second " ]'
ok '[ -z "$(ls -d "$HOME"/.config-backup-*/.config/helix/helix 2>/dev/null)" ]'

CASE="refuses to run when the shared checkout is missing"
setup; rm -rf "$DOTFILES"; run
ok '[ "$RC" -ne 0 ] && [ ! -e "$HOME/.claude/CLAUDE.md" ]'

CASE="~/.claude that is a link to the user's real Claude folder keeps all its data"
setup; mkdir -p "$T/realclaude/projects"; echo mem > "$T/realclaude/projects/m.md"; ln -s "$T/realclaude" "$HOME/.claude"; run
ok '[ -L "$HOME/.claude" ] && [ "$(cat "$HOME/.claude/projects/m.md")" = mem ]'
ok 'link_to "$T/realclaude/settings.json" "$DOTFILES/claude/settings.json"'

CASE="a skill that is a link in a repo is linked to its real folder (one hop)"
setup; mkdir -p "$AGENT_SKILLS/viaagents"; echo '# v' > "$AGENT_SKILLS/viaagents/SKILL.md"
ln -s "$AGENT_SKILLS/viaagents" "$AGENTS/viaagents"; run
ok 'link_to "$HOME/.claude/skills/viaagents" "$AGENT_SKILLS/viaagents"'

CASE="herdr: running state stays put, only config.toml is linked"
setup; mkdir -p "$HOME/.config/herdr"; echo live > "$HOME/.config/herdr/session.json"; echo old > "$HOME/.config/herdr/config.toml"; run
ok '[ -d "$HOME/.config/herdr" ] && [ ! -L "$HOME/.config/herdr" ]'
ok '[ "$(cat "$HOME/.config/herdr/session.json")" = live ]'
ok 'link_to "$HOME/.config/herdr/config.toml" "$DOTFILES/herdr/config.toml"'

CASE="normal runs exit 0"
setup; run
ok '[ "$RC" -eq 0 ]'

[ $FAILS -eq 0 ] && echo "all passed" || { echo "$FAILS failed"; exit 1; }
