# dotfiles

Shared by two macOS users on one Mac (`thomaslucking`, `jobtrekwork`). One checkout lives at
`/Users/Shared/dotfiles` with an inheritable `group:staff` ACL. Each user's home links into it, so an
edit made by either user shows up for both straight away. Global Claude instructions live in a second
shared checkout, `/Users/Shared/agents` (ThomasLucking/agents). Third-party skills live in `/Users/Shared/agent-skills`.

Why it is built this way, and the full setup spec: [.wayfinder/two-user-sync/SPEC.md](.wayfinder/two-user-sync/SPEC.md).

## Daily use

- Edit configs as usual (`~/.config/helix/...` and the rest are links into the shared checkout). Commit and push from `/Users/Shared/dotfiles`.
- `brew` is a fish function (`fish/functions/brew.fish`). Run as `jobtrekwork`, it calls Homebrew as `thomaslucking`.
  After `install`, `uninstall`/`remove`/`rm`, `reinstall`, `tap` or `untap` it refreshes `Brewfile`, which is a snapshot only. Never run `brew bundle cleanup`.
- Added a new app folder or file to the repo? Add it to `link.sh` and re-run `sh /Users/Shared/dotfiles/link.sh` as each user.

## Per user, never in this repo

- `~/.gitconfig` (each user's own email).
- Real (non-link) files in `~/.config/fish/conf.d/`, e.g. `dotnetup.fish`.
- `~/.config/gh/hosts.yml`, `fish_variables`, Claude memory and plugins, Raycast.
- Personal lines in `~/.claude/CLAUDE.md`, below the `@/Users/Shared/agents/global-CLAUDE.md` import.

## Setting up a user (or a new Mac)

1. If needed, create the shared folders with the ACL and clone into them: SPEC.md, Phase 2.
2. `git config --global --add safe.directory /Users/Shared/dotfiles` (and the same for `/Users/Shared/agents`).
3. `sh /Users/Shared/dotfiles/link.sh`. Anything in the way gets moved to `~/.config-backup-<date>/`.
4. New Mac only: `brew bundle --file=/Users/Shared/dotfiles/Brewfile`.

## Repair

Permissions drifted (a file moved in with `mv`, or a Time Machine restore):
`chmod -R +a "group:staff allow list,add_file,search,delete,add_subdirectory,delete_child,readattr,writeattr,readextattr,writeextattr,readsecurity,writesecurity,read,write,append,execute,file_inherit,directory_inherit" /Users/Shared/dotfiles`

Tests for `link.sh`: `sh tests/link_test.sh`.
