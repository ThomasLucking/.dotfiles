# Research 09: apps that rewrite their config folder

Ticket: [../issues/09-apps-rewriting-config.md](../issues/09-apps-rewriting-config.md)
Date: 2026-12-20. Machine: macOS 27.2 (Darwin 27.2.0).

**Question.** For btop, Raycast, configstore, mole, atuin and gh: does the app replace a symlink when it saves, write `0600` files, or write state, logs or secrets into its config folder? Verdict per app: link the folder, link per file, or untrack.

**Short answer.**

| App | Tracked files | What the app does to them | Verdict |
|---|---|---|---|
| btop | `btop/btop.conf` | Rewrites it **in place** on every exit (`save_config_on_exit = true`). Follows symlinks. Log goes to `~/.local/state`. | **Link folder**, and set `save_config_on_exit = false` |
| Raycast | `raycast/config.json` | Holds the `ray` CLI login token (written by `ray login`). Folder also gets `extensions/`, `node-compile-cache/`, `ai/`. | **Untrack** (+ rotate the token, see §2) |
| configstore | `configstore/*.json` | Pure state (npm update-notifier timestamps). Dir `0700`, files `0600`, new file per npm CLI. | **Untrack** (+ gitignore) |
| mole | `mole/mole.log`, `mole/operations.log` | Logs. Current mole writes them to `~/Library/Logs/mole`; the tracked copies are stale. Real config (`whitelist`, `purge_paths`) saves safely through symlinks. | **Untrack the logs**; link folder |
| atuin | `atuin/config.toml` | Only user config here; `atuin config set`/`atuin setup` rewrite it in place. History DB, key and session live in `~/.local/share/atuin`. | **Link folder** |
| gh | `gh/config.yml`, `gh/hosts.yml` | Writes both in place (`O_TRUNC`, `0600` on create). `hosts.yml` is the per-user account list and holds the token in plain text when no keychain is usable. | **Link per file**: `config.yml` only; **untrack** `hosts.yml` |

None of the six replaces a symlink on save: they all either write in place or resolve the link before an atomic rename (details below). The problems are about **content** (secrets, per-user state, logs, churn), not about broken links. Two writers create `0600` files (gh on create, configstore always); the inheritable ACL from research 01 already covers that.

Legend: **[src]** = upstream source at the commit given, **[doc]** = official docs, **[exp]** = observed on this Mac (`~/.config` live checkout and `git ls-files`). The Raycast token values were not printed or copied; only key names and lengths were checked.

---

## 1. btop: link folder, turn off save-on-exit

- On exit btop calls `Config::write()` when `save_config_on_exit` is true: [`src/btop.cpp` L238-239](https://github.com/aristocratos/btop/blob/d6bc536030fb0485a0cc944f47a18ee61c258aa3/src/btop.cpp#L238-L239). **[src]**
- `write()` opens `std::ofstream cwrite(conf_file, std::ios::trunc)`: [`src/btop_config.cpp` L840-844](https://github.com/aristocratos/btop/blob/d6bc536030fb0485a0cc944f47a18ee61c258aa3/src/btop_config.cpp#L840-L844). Truncate-and-write follows a symlink and keeps the inode, so a symlink survives. **[src]**
- The log file is `$XDG_STATE_HOME/btop.log`, default `~/.local/state/btop.log`, not the config folder: [`src/btop_config.cpp` L851-878](https://github.com/aristocratos/btop/blob/d6bc536030fb0485a0cc944f47a18ee61c258aa3/src/btop_config.cpp#L851-L878). **[src]**
- Live `~/.config/btop` holds `btop.conf` and an empty `themes/`. `git status` shows `M btop/btop.conf` right now: the save-on-exit rewrite already causes churn. **[exp]**
- Risk with two users: whichever user quits btop last overwrites the shared file with their session's settings. Set `save_config_on_exit = false` in the tracked file so only deliberate edits change it.

## 2. Raycast: untrack, rotate the token

- `raycast/config.json` has two keys, `accesstoken` and `token`, each a 43-character string. **[exp]** (values not printed)
- The file is written by the Raycast developer CLI (`ray`, shipped in `@raycast/api`, checked at 2.18.1). Its `login`/`logout`/`token` commands call `fs.writeFileSync(path.join(<dir>, "config.json"), …)` where `<dir>` is `path.join(os.homedir(), ".config", "raycast")` (`raycast-<flavor>` for other flavors): `dist/commands/login/index.js` and `dist/commands/logout/index.js` in the npm tarball. **[src]** `writeFileSync` writes in place, so a symlink would survive. That doesn't help here: it's a per-person API token.
- The same folder holds `extensions/` (already gitignored), `node-compile-cache/` and `ai/`. These are build/runtime state. **[exp]**
- **Security finding:** `raycast/config.json` was committed in `5f05b9c` (2026-05-03) and that commit is on `origin/main`. The GitHub repo `ThomasLucking/.dotfiles` is **PUBLIC**. Treat the token as leaked: revoke it (`ray logout` then `ray login`, or revoke it in Raycast's developer settings), then `git rm --cached raycast/config.json` and add `raycast/` to `.gitignore`. Removing it from history needs a history rewrite (`git filter-repo`); rotating comes first because the history is already public. **[exp]**
- Don't link the folder either: each user has their own Raycast account and extensions.

## 3. configstore: untrack

- `configstore` (used by update-notifier, firebase-tools and others) writes `~/.config/configstore/<id>.json` with `mkdirOptions = {mode: 0o700}` and `writeFileOptions = {mode: 0o600}`, using `writeFileSync` from `atomically`: [`index.js` L5, L29-30, L84-86](https://github.com/sindresorhus/configstore/blob/9e620772ec7c4a4ae8cdafe175608d4f6eb78ab7/index.js#L29-L30). **[src]**
- `atomically.writeFileSync` first does `realpathSync(filePath)` and writes the temp file next to the **resolved** path, then renames onto it: [`src/index.ts` L224-229, L325](https://github.com/fabiospampinato/atomically/blob/5d3af2b945ef332483f86ae9cbb18a3b19657eb7/src/index.ts#L224-L229). So a symlink would survive, but the file is `chmod`'d to `0600`. **[src]**
- Live folder is `drwx------` with `0600` files, and holds two untracked files (`update-notifier-@pandacss/`, `update-notifier-pake-cli.json`) that npm CLIs added since the last commit. Tracked content: `firebase-tools.json` is `{}`; `update-notifier-firebase-tools.json` has `optOut` and `lastUpdateCheck`. **[exp]** These are per-user timestamps, not config.
- Verdict: `git rm --cached -r configstore` and gitignore `configstore/`. Each user keeps their own folder.

## 4. mole: untrack the logs, link the folder

- Since commit [`7a0b4cf07`](https://github.com/tw93/Mole/commit/7a0b4cf07) (2026-03-15, "move logs to ~/Library/Logs/mole") the logs are `~/Library/Logs/mole/{mole.log,operations.log}`: [`lib/core/log.sh` L30-32](https://github.com/tw93/Mole/blob/aed6343ceae22a5afb4e961565c75fd68af17fa1/lib/core/log.sh#L30-L32). Logs are made private with `chmod go-rwx`, and rotated with `mv` (L48, L183-200). **[src]** The README says the same: "Cleanup activity is recorded in `~/Library/Logs/mole/operations.log`… disable it with `MO_NO_OPLOG=1`". **[doc]**
- Installed version is `mole 1.71.0`; `~/Library/Logs/mole/` exists and is in use. The tracked `mole/*.log` (last written 2026-04-11, `operations.log` 767 KB of deleted-file paths) are leftovers from the old location. **[exp]**
- Real mole config in `~/.config/mole` is `whitelist`, `whitelist_optimize` and `purge_paths` ([`lib/manage/whitelist.sh` L21-23](https://github.com/tw93/Mole/blob/aed6343ceae22a5afb4e961565c75fd68af17fa1/lib/manage/whitelist.sh#L21-L23); README). Saving a whitelist resolves the symlink chain (`mole_resolve_link_chain`), writes a `mktemp` file beside the resolved target, keeps the old mode and `mv`s it into place (L85-104). So a link survives. The temp file starts `0600`; the ACL covers that. **[src]**
- Verdict: `git rm --cached mole/*.log`, gitignore `mole/*.log*`. Linking the folder is safe for when whitelists get tracked. Note that the old logs list file paths from your machine and are in the public repo history.

## 5. atuin: link folder

- On first run atuin writes the example config with `File::create_new` only if `config.toml` is missing: [`crates/atuin-client/src/settings.rs` L1928-1930](https://github.com/atuinsh/atuin/blob/718cfb6fcddef3610fa24981468ac5b78a8f08ac/crates/atuin-client/src/settings.rs#L1928-L1930). **[src]**
- `atuin config set` and `atuin setup` rewrite it with `tokio::fs::write(config_file, …)` (in place, follows symlinks, keeps mode): [`crates/atuin/src/command/client/config.rs` L311, L396](https://github.com/atuinsh/atuin/blob/718cfb6fcddef3610fa24981468ac5b78a8f08ac/crates/atuin/src/command/client/config.rs#L311). **[src]**
- All state paths default to the data dir (`~/.local/share/atuin`): `history.db`, `records.db`, `key`, daemon pidfile, `kv.db`, `meta.db` ([`settings.rs` L1705-1720](https://github.com/atuinsh/atuin/blob/718cfb6fcddef3610fa24981468ac5b78a8f08ac/crates/atuin-client/src/settings.rs#L1705-L1720)). On this Mac those `0600` files are in `~/.local/share/atuin`, and `~/.config/atuin` holds only `config.toml`. **[src] [exp]**
- The sync key (`key`) is the secret, and it isn't in the config folder. Verdict: link folder. Don't set `key_path`/`db_path` to anything inside the config folder.

## 6. gh: link `config.yml` per file, untrack `hosts.yml`

- go-gh `writeFile` does `os.MkdirAll(dir, 0771)` and then `os.OpenFile(filename, O_RDWR|O_CREATE|O_TRUNC, 0600)`: [`pkg/config/config.go` L353-358](https://github.com/cli/go-gh/blob/23185debd028cc1336f7c99f05cebd2401ef0c4b/pkg/config/config.go#L353-L358). It writes in place (follows a symlink); `0600` applies only on create. That matches the live `drwxr-x--x` dir and `0600` files. **[src] [exp]**
- `hosts.yml` lists the logged-in account(s) and active user. The token goes to the system credential store; "if a credential store is not found or there is an issue using it gh will fallback to writing the token to a plain text file" (`--insecure-storage` forces that) ([gh auth login manual](https://cli.github.com/manual/gh_auth_login)). **[doc]** The tracked `hosts.yml` has keys `git_protocol`, `users`, `user` and no `oauth_token`. **[exp]**
- With two macOS users the keychain is per user, so a shared `hosts.yml` would claim an account whose token isn't in the other user's keychain. If either user ever falls back to plain-text storage, the token lands in the shared, tracked file. **Untrack `hosts.yml`.**
- `config.yml` (aliases, editor, git_protocol, prompt…) is safe to share. Link it per file, or link the folder and gitignore `gh/hosts.yml`. Per file is cleaner, because a folder link would put each user's `hosts.yml` in the same shared path.

## 7. Other tracked folders that look like state

From `git ls-files | awk -F/ '{print $1}' | sort | uniq -c` plus the file names. **[exp]**

| Path | Why it's state | Suggestion |
|---|---|---|
| `elinks/cookies`, `elinks/globhist`, `elinks/gotohist` | Browser cookies and history (cookies can hold session secrets) | Untrack; keep `bookmarks` only if wanted |
| `psysh/psysh_history`, `psysh/manual_update_check.json` | REPL history, update-check timestamp | Untrack (no config file tracked) |
| `uv/uv-receipt.json` | uv installer receipt | Untrack |
| `kitty/kitty.conf.bak`, `kitty/kitty.conf.pre-restore` | Backups (`*.bak` is already in `.gitignore` but was committed first) | Untrack |
| `kitty/kitty.app.icns` | Binary app icon | Probably keep (intentional icon); not state |
| `claude/skills/pr-review/scripts/__pycache__/*.pyc` | Python bytecode | Untrack, gitignore `__pycache__/` |
| `configstore/`, `mole/*.log`, `raycast/config.json`, `gh/hosts.yml` | Covered above | Untrack |

## Sources

- btop source @ `d6bc536`: `src/btop.cpp`, `src/btop_config.cpp` (github.com/aristocratos/btop)
- `@raycast/api` 2.18.1 npm tarball: `dist/commands/{login,logout,token}/index.js`
- configstore @ `9e62077`: `index.js`; atomically @ `5d3af2b`: `src/index.ts`
- Mole @ `aed6343`: `lib/core/log.sh`, `lib/manage/whitelist.sh`, `README.md`; commit `7a0b4cf07`
- atuin @ `718cfb6`: `crates/atuin-client/src/settings.rs`, `crates/atuin/src/command/client/config.rs`
- go-gh @ `23185de`: `pkg/config/config.go`; <https://cli.github.com/manual/gh_auth_login>
- Local: `git ls-files`, `ls -le ~/.config/<app>`, `git status --ignored`, `gh repo view --json visibility`
