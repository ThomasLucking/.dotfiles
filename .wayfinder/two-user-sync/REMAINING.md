# Remaining steps (need sudo or jobtrekwork's account)

Status 2026-12-20: thomaslucking is fully switched over. Shared checkouts exist and are pushed.
Time: about 20 min. Run everything in **your own terminal** (fish). Each step is copy-paste.

## 1. Rotate the Raycast token (2 min)
Sign out of Raycast and back in (or `ray logout`, then `ray login`). The old token is in the public repo's history.

## 2. Passwordless brew for jobtrekwork (2 min)
```fish
echo 'jobtrekwork ALL=(thomaslucking) NOPASSWD: /opt/homebrew/bin/brew' | sudo tee /etc/sudoers.d/brew
sudo chmod 440 /etc/sudoers.d/brew; sudo visudo -cf /etc/sudoers.d/brew
```
The last command must print `parsed OK`. If it doesn't, run `sudo rm /etc/sudoers.d/brew`.

## 3. Log jobtrekwork out
Apple menu → Log Out jobtrekwork, from that account. Or ask them to log out.

## 4. Switch jobtrekwork over (10 min)
```fish
sudo -u jobtrekwork -i fish
```
Then, **inside that shell**:
```fish
cd ~
# keep personal bits
git -c safe.directory='*' -C ~/.dotfiles diff zed/settings.json > ~/zed-settings.diff
diff ~/agents/global-CLAUDE.md /Users/Shared/agents/global-CLAUDE.md > ~/claude-md.diff
cp ~/.claude/settings.json ~/claude-settings.jw.json
# trust the shared repos
git config --global --add safe.directory /Users/Shared/dotfiles
git config --global --add safe.directory /Users/Shared/agents
# retire the old clones, then link
mv ~/.dotfiles ~/.dotfiles.pre-shared
mv ~/agents ~/agents.pre-shared
sh /Users/Shared/dotfiles/link.sh
# restore per-user files that lived in the old clone
cp ~/.dotfiles.pre-shared/gh/hosts.yml ~/.config/gh/
cp ~/.dotfiles.pre-shared/fish/conf.d/dotnetup.fish ~/.config/fish/conf.d/
exit
```
Then read `~/zed-settings.diff` and `~/claude-md.diff` (in jobtrekwork's home). Put anything still wanted back:
- Zed changes go in the shared file, and only if they're good for both users.
- Personal CLAUDE lines go below the import line in `~/.claude/CLAUDE.md`.

## 5. Checks as jobtrekwork (3 min)
Log in as jobtrekwork, open a terminal:
- `brew --version` works without asking for a password.
- `brew install hello` changes `/Users/Shared/dotfiles/Brewfile`. Then run `brew uninstall hello`.
  If the Brewfile doesn't change, the sudo PATH override didn't apply. Tell Claude.
- `claude`, then `/model`. `readlink ~/.claude/settings.json` still prints `/Users/Shared/dotfiles/claude/settings.json`.
- Edit any shared file and save it, then check that thomaslucking can edit it too.

## 6. In 2 weeks (after 2026-01-03)
Delete: `~/.dotfiles.pre-shared`, `~/Agents.pre-shared`, `~/.config/.git.pre-shared`, `~/.config-backup-*`
(thomaslucking). Also delete `~/.dotfiles.pre-shared`, `~/agents.pre-shared` and `~/.config-backup-*` (jobtrekwork).
