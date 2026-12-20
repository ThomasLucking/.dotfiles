# Configs and skills that live outside both repos

Type: grilling
Status: resolved
Blocked by: —

## Question

For each of these, decide whether to bring it into a shared repo, keep it per user, or delete it:
- `~/.config/nvim` → `~/neovim-config`. Is nvim still used, now that Helix is the editor?
- `~/dotfiles`, a clone of the third-party `Sin-cy/dotfiles` repo.
- The `mermaid` skill → `~/mermaid-skill/.claude/skills/mermaid`.

## Answer

Resolved 2026-12-20 (grilling with Thomas). All three are carried out during the cutover; nothing is deleted yet.
- **nvim:** delete `~/neovim-config` and the `~/.config/nvim` link. Helix is the editor. Facts: the config was a 694-byte `init.lua`, not in git, and nvim was last used around May 2026. jobtrekwork has no nvim config. The `neovim` brew formula can stay or go; leave that to the Brewfile snapshot.
- **`~/dotfiles`** (the Sin-cy third-party clone, untouched for 9 weeks, nothing links to it): delete it.
- **mermaid skill:** re-clone `WH-2099/mermaid-skill` into `/Users/Shared/agent-skills/`, point the skill link in the agents repo there, and delete `~/mermaid-skill`.
