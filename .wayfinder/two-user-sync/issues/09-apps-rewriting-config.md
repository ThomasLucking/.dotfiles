# Which linked apps break symlinks or permissions when they save?

Type: research
Status: resolved
Blocked by: —

## Question

Among the apps whose config folders get linked into the shared checkout, which ones do any of the following when they save: replace a symlink with a real file, write private (0600) files, or write state, logs or secrets into the config folder? Covers btop (`save_config_on_exit = true`), Raycast (`raycast/config.json` holds a token), configstore, mole (`operations.log`), atuin and gh. Zed and Helix are already covered by "Shared checkout permissions on macOS". For each app the result is one of: link the folder, link per file, or don't track it.

## Research

Findings: [../research/09-apps-rewriting-config.md](../research/09-apps-rewriting-config.md). None of the six apps replaces a symlink on save. The problems are secrets, per-user state and logs.

| App | Verdict |
|---|---|
| btop | Link folder; set `save_config_on_exit = false` (rewrites in place on every exit → churn) |
| Raycast | Untrack `raycast/`. The `ray` CLI token is in public git history (`5f05b9c`): **rotate it** |
| configstore | Untrack + gitignore (npm update-notifier state, `0700`/`0600`) |
| mole | Untrack `*.log` (stale; mole now logs to `~/Library/Logs/mole`); link folder |
| atuin | Link folder (state lives in `~/.local/share/atuin`) |
| gh | Link `config.yml` per file; untrack `hosts.yml` (per-user account, plain-text token fallback) |

Other state to untrack: `elinks/{cookies,globhist,gotohist}`, `psysh/*`, `uv/uv-receipt.json`, `kitty/*.bak`/`*.pre-restore`, `claude/skills/pr-review/scripts/__pycache__/`.

## Answer

Resolved 2026-12-20 (research). No app in the list replaces a symlink when it saves. The risks are secrets, state, logs and constant rewrites. Verdicts:
- **btop:** link the folder. Recommended: `save_config_on_exit = false`. btop rewrites `btop.conf` on every exit, which is where JW's diff came from. To confirm in "Cutover order".
- **Raycast:** untrack (it holds a token).
- **configstore:** untrack and gitignore (npm update-check state, 0600 files).
- **mole:** link the folder. Untrack both logs; mole now logs to `~/Library/Logs/mole`.
- **atuin:** link the folder (its data lives in `~/.local/share/atuin`).
- **gh:** link only `config.yml` (per file). Untrack `hosts.yml`, which holds each user's account and can hold a token.
- **Also untrack:** `elinks/` (cookies and history), `psysh/`, `uv/uv-receipt.json`, the kitty `.bak` and `.pre-restore` files, and `claude/skills/pr-review/scripts/__pycache__/`.
Details: [research/09-apps-rewriting-config.md](../research/09-apps-rewriting-config.md).
