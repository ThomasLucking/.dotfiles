# Map: Sync two macOS users on Homebrew (no Nix)

Label: wayfinder:map
Charted: 2026-12-20

## Destination

A ready-to-run spec for keeping `thomaslucking` and `jobtrekwork` (same Mac) in sync on brew packages, dotfiles, and shared Claude Code setup, with every decision made, so that one 1–2 hour session can set it up.

## Notes

- Domain: macOS multi-user, Homebrew, dotfiles, Claude Code config. No Nix.
- Settled while charting (2026-12-20):
  - Sync covers brew packages, dotfiles, and Claude Code (skills, global CLAUDE.md, settings.json + hooks). It does **not** cover project folders, memory or plugins; those stay per user.
  - Two-way: either user can edit.
  - **One shared checkout** of `ThomasLucking/.dotfiles` in `/Users/Shared/dotfiles`, group-writable, and both users symlink into it.
  - **One shared Homebrew** (`/opt/homebrew`, owned by `thomaslucking`). `jobtrekwork` runs brew through a passwordless sudoers rule (`sudo -u thomaslucking brew`) wrapped in a fish alias.
  - Per-user differences go in small untracked local override files.
  - Delete `flake.nix`, `flake.lock`, `home.nix` and the `result` symlink.
  - Stop tracking `fish/fish_variables`.
- Both users already run fish (`/opt/homebrew/bin/fish`), and both are admins.
- Tracker: local markdown in this folder (`issues/NN-*.md`, with `Type:`, `Status:` and `Blocked by:` lines).
- Skills for sessions: grilling, domain-modeling, research.

## Decisions so far

<!-- one line per resolved ticket: [title](issues/NN-x.md): gist -->

- [Inventory hard-coded per-user paths and secrets](issues/02-inventory-per-user-paths.md): about 6 paths need `~`/`$HOME`, and 5 files should be untracked. A Raycast token is leaked in the public repo. Global Claude instructions live outside the repo in `~/Agents`.
- [Shared checkout permissions on macOS](issues/01-shared-checkout-permissions.md): an inheritable `group:staff` ACL set before cloning, `core.sharedRepository=group`, and a per-user `safe.directory`. `mv` and Time Machine restores drop the ACL, so re-run `chmod -R +a`.
- [Reconcile the two drifted clones](issues/03-reconcile-drifted-clones.md): `origin/main` plus TL's helix and rex changes plus JW's fish, aerospace, btop, voxel skill and zed keymap changes. Zed settings: the committed version wins, and JW re-adds personal bits. The Antigravity PATH line is dropped.
- [Per-user override layout](issues/04-per-user-override-layout.md): no per-user file inside the checkout. fish is linked file by file and `conf.d` keeps each user's own files. `~/.gitconfig` stays per user. jj and Zed are fully shared, with the Zed rust-analyzer path removed.
- [How each home links into the shared checkout](issues/05-linking-tool.md): a small `link.sh` with an explicit list. It links whole folders, except fish and `~/.claude`, which are linked per file. Anything in the way is backed up to `~/.config-backup-<date>/`. One list for both users.
- [Brewfile policy](issues/06-brewfile-policy.md): the Brewfile is a snapshot only. A shared fish `brew` wrapper re-dumps it after every install or uninstall, and for `jobtrekwork` it also adds the `sudo -u thomaslucking`. No automatic cleanup.
- [Single source for global Claude instructions](issues/07-claude-instructions-source.md): a second shared checkout of the `agents` repo at `/Users/Shared/agents`. `~/.agents/skills` moves to `/Users/Shared/agent-skills`, holding the union of both users' skills. thomaslucking's live CLAUDE.md and settings.json win.
- [Configs and skills that live outside both repos](issues/10-configs-outside-repo.md): delete the nvim config and the Sin-cy `~/dotfiles` clone. The mermaid skill moves into the shared `agent-skills` folder.
- [Does Claude Code keep a symlinked settings.json?](issues/08-claude-symlinked-settings.md): yes, if the link is one hop. CLAUDE.md can't be a link, so it becomes a per-user file that imports the shared one.
- [Which linked apps break symlinks or permissions when they save?](issues/09-apps-rewriting-config.md): none replace symlinks. Untrack Raycast, configstore, logs, elinks, psysh and `gh/hosts.yml`. gh is linked per file, and btop gets `save_config_on_exit = false`.
- [Cutover order](issues/11-cutover-order.md): **[SPEC.md](SPEC.md)**, 6 phases plus rollback, run from TL's session. Raycast token is rotated only. Old clones are kept for 2 weeks.

## Not yet specified

_(empty: the destination is reached. See [SPEC.md](SPEC.md))_


## Out of scope

- Syncing project folders (`~/dev`). Projects already live in git, so each user clones them.
- Nix / nix-darwin / home-manager.
- Syncing to a second machine. The design shouldn't block it, but it isn't planned here.
