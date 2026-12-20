# Single source for global Claude instructions

Type: grilling
Status: resolved
Blocked by: —

## Question

Global CLAUDE.md, `rules/`, `SKILLS.md` and `SKILLS-ROUTING.md` currently come from `~/Agents` (TL) and `~/agents` (JW), which are separate copies outside the dotfiles repo, while the repo also has `claude/CLAUDE.md`. Which one becomes the single shared source? Options: move `Agents/` into the repo, symlink the repo's `claude/` to it, or keep `~/Agents` as its own shared checkout. What happens to the copy that loses?

Added by "How each home links into the shared checkout": the same question covers `~/.agents/skills`. Many repo skills are symlinks into that folder, and it differs per user (TL has 43, JW has 18). TL's live `~/.claude/settings.json` has also drifted from the repo copy, which is missing `env`, `model` and `permissions`. Which version wins?

## Answer

Resolved 2026-12-20 (grilling with Thomas).
- **Single source:** the `ThomasLucking/agents` repo becomes a **second shared checkout** at `/Users/Shared/agents`, set up with the same ACL steps as the dotfiles checkout. Each user's `~/.claude/CLAUDE.md`, `rules`, `SKILLS.md`, `SKILLS-ROUTING.md` and skills link into it, through the same `link.sh`. The stale `claude/CLAUDE.md` in dotfiles gets deleted. Dotfiles keeps `claude/settings.json`, the hooks and the statusline.
- **`~/.agents/skills`** (the third-party skills that `npx skills` installs, plus `.skill-lock.json`) moves to one shared folder, `/Users/Shared/agent-skills`, with the same ACL. It holds the union of both users' skills, and each user's `~/.agents` links to it. Skill links in the agents repo that use absolute `/Users/thomaslucking/...` paths get rewritten to point at the shared path.
- **Whose version wins:** thomaslucking's live `global-CLAUDE.md` and `~/.claude/settings.json` become the shared versions, with paths changed to `~`. Before the cutover, jobtrekwork diffs their copies and re-adds anything they want.

Facts: the agents repo also contains skills that link outside every repo, such as `mermaid` → `~/mermaid-skill/...` and `laravel-best-practices` → `~/Agents/laravel/...`. The second one can be fixed by making it relative.
