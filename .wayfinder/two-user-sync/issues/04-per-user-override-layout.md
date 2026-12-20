# Per-user override layout

Type: grilling
Status: resolved
Blocked by: 02

## Question

Where do the per-user local files live, what are they named, and how does each tool load them? Tools to cover: fish (`conf.d/local.fish`?), git (`[include] ~/.gitconfig.local`), Claude (`settings.local.json`?), and anything else the inventory turns up. Which items become `$HOME`-relative, and which become per-user?

## Answer

Resolved 2026-12-20 (grilling with Thomas). Rule: **no per-user file ever lives inside the shared checkout.** Each user's own overrides sit next to the shared links in their own home folder.

| Tool | Shared | Per-user |
|---|---|---|
| fish | `config.fish`, `functions/`, and the shared `conf.d/*.fish`, **each linked as its own file** | `~/.config/fish/conf.d/` stays a real folder. Any file in it that isn't a symlink is that user's own, e.g. JW's `dotnetup.fish`. fish loads them automatically. `fish_variables` is untracked |
| git | nothing (out of the repo) | `~/.gitconfig` stays entirely per user. TL uses `telucking@gmail.com` and JW uses the GitHub noreply address |
| jj | `jj/config.toml` including `telucking@gmail.com` for both users (same person) | none |
| Zed | `settings.json` with the rust-analyzer path **removed**, so Zed finds it on PATH | none |
| Claude | `settings.json` and hooks, with paths changed to `~/.claude/...` | none needed. Memory and plugins already stay per user |

Constraint for the linking ticket: fish has to be linked file by file (stow `--no-folding` or similar), never the whole folder.
Fact found: TL currently links only `helix` and `nvim` into `~/.config`, and most of TL's configs are real folders. JW links most of them into its own clone.
