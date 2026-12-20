# Research 08: does Claude Code keep a symlinked settings.json?

Ticket: [../issues/08-claude-symlinked-settings.md](../issues/08-claude-symlinked-settings.md)
Date: 2026-12-20. Claude Code **2.1.353** (`claude --version`), macOS (Darwin 27.2.0).

**Question.** If `~/.claude/settings.json`, `~/.claude/CLAUDE.md` and `~/.claude/skills/*` are symlinks into `/Users/Shared/dotfiles` and `/Users/Shared/agents`, does Claude Code keep the links when it writes settings, or replace them with regular files? Does Claude Code have a settings include/override at user scope?

**Short answer.** **Preserved, for a single-hop symlink.** The settings writer resolves the link and does an atomic save (temp file + `rename`) *in the target's directory*, so the link stays and the shared file gets the change. Three consequences matter for the two-user plan:

1. The link must be **one hop** (`~/.claude/settings.json → /Users/Shared/dotfiles/claude/settings.json`, where the target is a regular file). A link to a link breaks: the writer resolves only one hop (§3).
2. Each save creates a **new file** (new inode). Its owner is the user who saved, and an ACL set *on the file* is lost. The mode bits are kept. Only an **inheritable ACL on the directory** survives, which is what research 01 already recommends (§2).
3. The target **directory** must be writable by both users, because the temp file is created there.

`CLAUDE.md` and skills are never rewritten by settings writes. The Edit/Write tools **refuse** to write through a symlink and do not replace it (§4). Claude Code has **no include/extends for settings.json**. CLAUDE.md does support `@path` imports (§5).

Legend: **[doc]** = code.claude.com docs, **[issue]** = anthropics/claude-code GitHub issue, **[exp]** = experiment on this Mac in `/private/tmp/claude-501/s/276933264674/scratchpad/cc-test`, with `HOME` and `CLAUDE_CONFIG_DIR` both pointed into the scratchpad. The real `~/.claude` and `/Users/Shared` were not touched.

---

## 1. Experiment: settings writes through a symlink [exp]

Setup: `cfg/settings.json -> shared/settings.json` (absolute, one hop). Two non-interactive commands that write user settings:

- `claude auto-mode reset -y` (removes the `autoMode` key from user settings)
- `claude plugin marketplace add <dir> --scope user` / `marketplace remove` (adds or removes `extraKnownMarketplaces`)

Results, the same for every write:

| Check | Before | After |
|---|---|---|
| `cfg/settings.json` | symlink → `shared/settings.json` | **still the same symlink** |
| Content of `shared/settings.json` | original | **updated** (key removed / added) |
| Inode of target | 126070290 | 126070320 → new on every write (atomic rename) |
| Mode of target | `0664`, then `0600` | **kept** (`0664`, then `0600`) |
| File-level ACL `group:staff allow read,write` | present | **gone** |
| Inheritable ACL on `shared/` | — | file shows `group:staff inherited allow read,write` |

The inherited ACL on the new file shows that the temp file is created inside the target's directory. Research 01 found that a file renamed in from elsewhere keeps its old ACL instead of inheriting.

Not tested: the interactive paths (`/config`, `/model`, "always allow" in a permission prompt). They cannot be triggered without a TTY and a signed-in session. Issue reports show that `/model` and `/effort` write through the same atomic settings writer and hit the same symlink code (§3). So the result very likely applies to them too, but this is inferred, not observed.

## 2. What this means for two users sharing one file

- After user A saves, the file belongs to A, with A's mode bits. Without an ACL, B could lose write access. Mode is kept, so a `0664` file stays group-writable, but the group comes from the directory (BSD semantics, see research 01).
- **Fix:** put the inheritable `staff` ACL on `/Users/Shared/dotfiles/claude/`, as research 01 §2 describes. Every new file that Claude Code renames into place then gets `group:staff allow read,write` again. **[exp]**
- Claude Code watches the settings file through the symlink target (`Detected change to …/settings.json (via symlink target …)` in the debug log in #116529). A save by one user is therefore picked up live by the other user's running session. **[issue]**

## 3. Known symlink bugs (GitHub issues)

- **#78162 (open, filed 2026-07-16, still reproduced on 2.1.339):** "Atomic write to ~/.claude/settings.json fails with EROFS/EACCES when the file is a symlink-to-a-symlink." The writer "resolves the symlink **one hop** and places the temp file next to the first target." If the middle hop is in a read-only directory, the save fails. If the middle hop's directory is writable, the save "silently replaces the intermediate symlink with a regular file", which splits the chain. A comment shows `/model` reporting `couldn't save it as your default … (EACCES)` and `/effort` failing on the same path. That confirms the interactive commands use this writer. <https://github.com/anthropics/claude-code/issues/78162> **[issue]**
  → **Use a single absolute hop** from `~/.claude/settings.json` to a regular file. Don't chain links (for example through a stow or home-manager state dir), and don't point at another user's `~/.claude/settings.json`.
- **#116529 (open, 2026-12-11):** if a symlinked `settings.json` is briefly dangling, for example during a `git checkout` or while relinking, a running session can drop user settings for the rest of its life. The transcript retention sweep then ran with the 30-day default instead of `cleanupPeriodDays`, and deleted about 1,400 transcripts. <https://github.com/anthropics/claude-code/issues/116529> **[issue]**
  → Never leave the link dangling while sessions run. Operations that do a delete-then-create on the target are risky, and git itself writes files atomically. Back up `~/.claude/projects` if you set `cleanupPeriodDays`.
- **#66559 (open), plus comments:** settings writes fail with "Refusing to write through symlink" when a **directory** in the path (for example `.claude/`) is a symlink, not the file itself. <https://github.com/anthropics/claude-code/issues/66559> **[issue]**
  → Keep `~/.claude` a real directory and link individual files/subdirs only. That matches the plan.

## 4. CLAUDE.md and skills

- Claude Code never rewrites `~/.claude/CLAUDE.md` or skills as a side effect of `/config`, `/model` or permission prompts. Those touch only settings files. **[doc: settings page, "Commands you run inside a session mostly save your choice … writes it to your settings files"]**
- When Claude is asked to edit them, the Edit/Write tools **refuse** to write through a symlink: `Refusing to write through symlink: …/CLAUDE.md. Resolve the symlink and pass the real target path explicitly.` A commenter calls this "an intentional safety measure" (not confirmed as the maintainers' position). The link is left intact, and editing the real target path works. (#66559, reproduced on 2.1.172 and 2.1.234.) **[issue]** So the link is preserved, but Claude has to be pointed at `/Users/Shared/...` paths for edits. Not re-tested on 2.1.353 (it needs a signed-in model session).
- Skills in symlinked dirs: the same refusal probably applies to files under a symlinked `~/.claude/skills/<name>/` (the directory-symlink variant in #66559). This is inferred, not tested.
- The docs explicitly support symlinks for `.claude/rules/` and `CLAUDE.md`. A symlink whose target is a network path (`/net`, `/Network`, UNC) is not followed. `/Users/Shared` is local, so this is fine. <https://code.claude.com/docs/en/memory> ("Share rules across projects with symlinks") **[doc]**

## 5. Layering a per-user file on a shared one

- **settings.json has no include/extends/import key.** The settings page lists exactly four file scopes plus `--settings`. Highest first: Managed > `--settings` (command line) > project local > shared project > **User** (`~/.claude/settings.json`). There is one user-scope file. Arrays such as `permissions.allow` merge across scopes, and scalars take the highest-precedence value. <https://code.claude.com/docs/en/settings> ("Settings files and precedence", "Lists merge instead of overriding") **[doc]**
- The closest mechanisms:
  - `claude --settings <file>` (via a shell alias or wrapper) loads an extra file for the session, **above** user settings. You could keep per-user prefs in a real `~/.claude/settings.json` and pass the shared file with `--settings`. But then the *shared* file wins on conflicts, and `/config` and `/model` still write to the per-user file. Some user-only keys (for example `prependPlugins`) can't be set via `--settings`. **[doc]**
  - Managed settings (`managed-settings.json` in a system directory, needs admin) apply to both users at the **highest** precedence. That is good for shared policy and bad for prefs a user should be able to change. **[doc]**
- **CLAUDE.md has real includes:** `@path/to/file` imports, recursive up to 4 hops, relative to the importing file. Imports from user-scope `~/.claude/CLAUDE.md` load without an approval dialog. So each user can keep a real `~/.claude/CLAUDE.md` containing `@/Users/Shared/agents/CLAUDE.md` plus personal lines. This also avoids the Edit-tool symlink refusal for personal edits. <https://code.claude.com/docs/en/memory> ("Import additional files") **[doc]**

## 6. Recommendation

- `settings.json`: a single-hop symlink is fine. Requirements: an inheritable `staff` ACL on `/Users/Shared/dotfiles/claude/` (research 01), a regular file as the target, and no dangling-link windows. If per-user divergence is needed, the only native option is `--settings` layering, with the caveats above. Otherwise keep per-user differences out of the shared file. Model and theme picks by one user will change it for both.
- `CLAUDE.md`: prefer a real per-user file with `@/Users/Shared/agents/CLAUDE.md` over a symlink.
- `skills/*`: symlinks are fine for loading. Edit skills via their `/Users/Shared/agents/...` path.
