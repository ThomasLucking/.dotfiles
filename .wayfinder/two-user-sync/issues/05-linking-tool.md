# How each home links into the shared checkout

Type: grilling
Status: resolved
Blocked by: 01

## Question

What creates and repairs the symlinks from each user's `~/.config`, `~/.claude` and other home files into `/Users/Shared/dotfiles`? Options are GNU stow (`brew install stow`), a small `link.sh`, or keeping the hand-made symlinks. It has to be idempotent and safe to re-run, and it must not overwrite existing files silently.

Constraints from resolved tickets: fish must be linked file by file so `conf.d/` stays a real per-user folder (see "Per-user override layout"). Before the cutover, TL's `~/.config` holds real folders, not links, so whatever does the linking has to back them up or refuse to overwrite them.

## Answer

Resolved 2026-12-20 (grilling with Thomas).
- **Tool:** a small `link.sh` in the repo root (about 40 lines). It holds an explicit list of `repo path → home path` pairs. No stow, and no repo restructuring. It is idempotent, so running it again re-links without side effects.
- **Granularity:** whole-folder links for most apps (helix, zed, aerospace, btop, …). **Per-file** links only for fish (`config.fish`, `functions/*`, and the shared `conf.d/*`) and for `~/.claude`. Both of those folders also hold per-user files.
- **Conflicts:** if a real file or folder sits where a link should go, the script moves it to `~/.config-backup-<date>/`, then links, and prints what it moved.
- **List:** one list in the repo, used for both users. Folders that don't apply on macOS (e.g. `hypr`) are left out.

Facts found while resolving, which affect the Claude tickets:
- TL's `~/.claude/settings.json` is a **real file that has drifted** from the repo's `claude/settings.json`. The live file also has `env`, `model` and `permissions` keys, so the repo copy is stale. The live one has to be reconciled into the repo before the cutover.
- Many of the skills in `claude/skills/` are symlinks into `~/.agents/skills`. That folder is **per user and different**: TL has 43 skills, JW has 18. The repo README also says the repo "is `~/.config`" and should be cloned there. That's out of date and needs rewriting after the cutover.
