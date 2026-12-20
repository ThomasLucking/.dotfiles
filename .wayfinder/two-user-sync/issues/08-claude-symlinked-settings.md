# Does Claude Code keep a symlinked settings.json?

Type: research
Status: resolved
Blocked by: —

## Question

If `~/.claude/settings.json` is a symlink to `/Users/Shared/dotfiles/claude/settings.json`, does Claude Code keep the symlink when it writes settings (through `/config`, `/model`, or a permission "always allow")? Or does it replace the link with a real file? The same question applies to `~/.claude/CLAUDE.md` and the skills folders, which link into `/Users/Shared/agents`. If it does replace the link, what is the workaround?

## Research

- **Preserved** for a single-hop link (tested on 2.1.353 in an isolated config dir): settings writes go through the link with an atomic temp+rename in the target's directory. The link stays, and the shared file gets the change.
- Each save creates a new file: the owner becomes whoever saved, a file-level ACL is lost, and the mode is kept. An inheritable `staff` ACL on the target **directory** (research 01) restores access.
- Don't chain links. The writer resolves only one hop (#78162), so a chain either fails or silently splits. A dangling link mid-session can drop user settings (#116529).
- There is no settings include. `--settings <file>` layers a file above user settings. For CLAUDE.md, use a real file with `@/Users/Shared/agents/CLAUDE.md` (the Edit tool refuses to write through symlinks, #66559).
- Details and sources: [../research/08-claude-symlinked-settings.md](../research/08-claude-symlinked-settings.md)

## Answer

Resolved 2026-12-20 (research, Claude Code 2.1.353). A **one-hop** symlink from `~/.claude/settings.json` to a regular file is preserved when Claude Code writes settings. This was tested for writes from the command line; for `/model` and the others it's inferred, because they use the same writer. Consequences for the cutover:
- `settings.json` can be a symlink straight to `/Users/Shared/dotfiles/claude/settings.json`. It must never be a link to a link.
- Every save replaces the file, so its owner becomes whoever saved and any ACL on the file itself is lost. The folder's inheritable `staff` ACL covers this.
- **CLAUDE.md:** Claude won't edit through a symlink. So `~/.claude/CLAUDE.md` becomes a **real per-user file** containing `@/Users/Shared/agents/global-CLAUDE.md`. This adjusts how the "Single source for global Claude instructions" decision is carried out; the decision itself is unchanged.
- There's no settings include at user scope. `--settings <file>` is the only way to layer one file over another, and it isn't needed now.
Details, with the GitHub issues the agent cites: [research/08-claude-symlinked-settings.md](../research/08-claude-symlinked-settings.md).
