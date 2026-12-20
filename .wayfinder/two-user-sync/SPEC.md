# Spec: two-user sync on one Mac (Homebrew, no Nix)

Users: `thomaslucking` (TL, owns Homebrew) and `jobtrekwork` (JW). Both are admins and both use fish.
Every decision here comes from the map: [map.md](map.md). Each step names the user who runs it.
JW steps are run from TL's terminal with `sudo -u jobtrekwork -i` while JW is logged out.
Estimated time: 1.5–2 hours in one sitting.

## End state

```
/Users/Shared/dotfiles      ← ThomasLucking/.dotfiles   (one checkout, group:staff inheritable ACL)
/Users/Shared/agents        ← ThomasLucking/agents      (same ACL)
/Users/Shared/agent-skills  ← old ~/.agents/skills of both users merged, plus mermaid-skill (same ACL)

each user:
  ~/.config/<app>          → /Users/Shared/dotfiles/<app>        (whole folder: helix, zed, aerospace, btop, atuin, mole, …; herdr per file)
  ~/.config/fish/          real folder; config.fish, functions/*, shared conf.d/* linked per file
  ~/.config/gh/config.yml  → per-file link (hosts.yml stays per user)
  ~/.claude/settings.json  → /Users/Shared/dotfiles/claude/settings.json   (one hop only)
  ~/.claude/{hooks,statusline*}, skills/* → shared, per file
  ~/.claude/CLAUDE.md      real file: "@/Users/Shared/agents/global-CLAUDE.md"
  ~/.claude/{rules,SKILLS.md,SKILLS-ROUTING.md} → /Users/Shared/agents/...
  ~/.agents/skills         → /Users/Shared/agent-skills
  ~/.gitconfig             per user (not shared)
brew: one /opt/homebrew (TL). A fish `brew` function runs brew as TL when JW calls it and re-dumps the Brewfile.
```

## Phase 0: before anything (TL, about 10 min)

1. **Rotate the Raycast token.** Run `ray logout` then `ray login`, or sign out and back in through the Raycast UI. History is **not** rewritten. [Inventory](issues/02-inventory-per-user-paths.md)
2. **JW keeps their personal bits.** As JW (`sudo -u jobtrekwork -i`), save these files somewhere outside both repos:
   - `git -C ~/.dotfiles diff zed/settings.json > ~/zed-settings.diff`
   - `diff ~/agents/global-CLAUDE.md ~thomaslucking/Agents/global-CLAUDE.md > ~/claude-md.diff`
   - `cp ~/.claude/settings.json ~/claude-settings.jw.json`
3. **Push agents:** `git -C ~/Agents push`. TL's copy is 2 commits ahead of origin. JW's `~/agents` has 1 uncommitted file; check it as JW and commit or drop it.

## Phase 1: one clean dotfiles commit (TL, in `~/.dotfiles`, about 30 min)

Apply the agreed merges from [Reconcile the two drifted clones](issues/03-reconcile-drifted-clones.md). Copy JW's changed files from `/Users/jobtrekwork/.dotfiles` with `cp`, then edit them as listed.
- helix theme `saffron_nightfall` plus its theme file. The rex zoom binding and `rex/themes/`.
- JW's `fish/config.fish`, **without** the Antigravity `/Users/jobtrekwork/.local/bin` line. The AeroSpace monitor. The btop config with **`save_config_on_exit = false`**. The blender-voxel skill and `blender_send.py`. The Zed `cmd-shift-g` key.

Fix the paths from the [inventory](issues/02-inventory-per-user-paths.md):
- `claude/settings.json`: copy in TL's **live** `~/.claude/settings.json`, and change `/Users/thomaslucking/` to `~/`.
- `claude/skills/blender-voxel/SKILL.md`: change it to a path under `~`.
- `zed/settings.json`: delete the rust-analyzer `path`.
- `zellij/config.kdl`: delete the comment on line 2.

Delete: `flake.nix`, `flake.lock`, `home.nix`, `result`, `claude/CLAUDE.md`.

Stop tracking these and add them to `.gitignore` ([apps research](issues/09-apps-rewriting-config.md)):
`fish/fish_variables`, `raycast/`, `configstore/`, `mole/*.log`, `elinks/`, `psysh/`, `uv/uv-receipt.json`, `gh/hosts.yml`, kitty `*.bak`/`*.pre-restore`, `**/__pycache__/`.

Add the new files:
- **`Brewfile`**: `brew bundle dump --force --file=Brewfile`.
- **`link.sh`**: see Phase 3 for its contract.
- **`fish/functions/brew.fish`**: see Phase 4.
- **README**: rewrite it for the shared-checkout model, and remove the "clone into `~/.config`" instructions.

Check with `git status`, then commit and push (TL runs this).

## Phase 2: shared folders (TL, about 10 min)

Do this for each of `dotfiles`, `agents` and `agent-skills`. The ACL must be set **before** the folder gets any files. [Research](research/01-shared-checkout-permissions.md)
```fish
set -l ACE "group:staff allow list,add_file,search,delete,add_subdirectory,delete_child,readattr,writeattr,readextattr,writeextattr,readsecurity,writesecurity,read,write,append,execute,file_inherit,directory_inherit"
for d in dotfiles agents agent-skills
    sudo mkdir /Users/Shared/$d; sudo chown thomaslucking:staff /Users/Shared/$d; chmod 775 /Users/Shared/$d; chmod +a $ACE /Users/Shared/$d
end
git clone --config core.sharedRepository=group git@github.com:ThomasLucking/.dotfiles.git /Users/Shared/dotfiles
git clone --config core.sharedRepository=group git@github.com:ThomasLucking/agents.git   /Users/Shared/agents
cp -R ~/.agents/skills/. /Users/Shared/agent-skills/          # cp, never mv (mv drops the ACL)
cp -Rn /Users/jobtrekwork/.agents/skills/. /Users/Shared/agent-skills/   # add JW-only skills, don't overwrite
cp ~/.agents/.skill-lock.json /Users/Shared/agent-skills/
git clone git@github.com:WH-2099/mermaid-skill.git /Users/Shared/agent-skills/mermaid-skill
```
In `/Users/Shared/agents`, rewrite the skill links that point at `/Users/thomaslucking/.agents/skills/...` or `../../../.agents/...` so they point at `/Users/Shared/agent-skills/...`. Point `mermaid` at `/Users/Shared/agent-skills/mermaid-skill/.claude/skills/mermaid`, and make `laravel-best-practices` and `schematic-writer` relative. Then commit and push agents.
Both users then run (JW through `sudo -u jobtrekwork -i`):
`git config --global --add safe.directory /Users/Shared/dotfiles; git config --global --add safe.directory /Users/Shared/agents`

## Phase 3: `link.sh` contract ([decision](issues/05-linking-tool.md))

- About 40 lines of POSIX sh in the repo root, holding an explicit list of `source → target` pairs. The `$HOME` of whoever runs it is the target.
- For each pair: if a real file or folder is in the way, move it to `~/.config-backup-<date>/` and print the move. Then `ln -sfn`. Running it a second time changes nothing.
- Whole-folder links into `~/.config`: aerospace, atuin, btop, gh-dash, helix, herdr, jj, kitty, mole, neofetch, rex, sketchybar, starship.toml, zed, zellij. Leave out `hypr` and anything that's no longer tracked.
- Per-file links: fish (`config.fish`, each `functions/*`, each tracked `conf.d/*`) and gh (`config.yml`).
- Claude: `settings.json`, `statusline*.sh`, `hooks/*` and each skill in `/Users/Shared/dotfiles/claude/skills/*`. Then from agents: `rules`, `SKILLS.md`, `SKILLS-ROUTING.md`, and each agents skill folder linked into `~/.claude/skills/`. Each link points straight at its target, one hop, never a link to a link ([research](research/08-claude-symlinked-settings.md)).
- `~/.agents/skills` → `/Users/Shared/agent-skills`.
- Writes `~/.claude/CLAUDE.md` as a **real file** containing `@/Users/Shared/agents/global-CLAUDE.md`, but only when the file is missing.
- Never touches `~/.gitconfig`, `~/.config/fish/conf.d/` files that aren't in the repo, `fish_variables`, or Claude memory and plugins.

## Phase 4: brew for both users (TL, about 10 min, [decision](issues/06-brewfile-policy.md))

1. `sudo visudo -f /etc/sudoers.d/brew` and add:
   `jobtrekwork ALL=(thomaslucking) NOPASSWD: /opt/homebrew/bin/brew`
2. `fish/functions/brew.fish` (shared):
   ```fish
   function brew --wraps brew
       set -l run /opt/homebrew/bin/brew
       test (whoami) = thomaslucking; or set run sudo -Hu thomaslucking /opt/homebrew/bin/brew
       $run $argv; set -l rc $status
       if test $rc -eq 0; and contains -- "$argv[1]" install uninstall remove rm reinstall tap untap
           $run bundle dump --force --file=/Users/Shared/dotfiles/Brewfile
       end
       return $rc
   end
   ```
3. Never run `brew bundle cleanup`.

## Phase 5: switch each user over (about 15 min each)

TL first, then JW through `sudo -u jobtrekwork -i`:
1. `mv ~/.dotfiles ~/.dotfiles.pre-shared`. Also rename TL's `~/Agents` and JW's `~/agents` to `*.pre-shared`, and the old `~/.agents` to `~/.agents.pre-shared`.
2. `sh /Users/Shared/dotfiles/link.sh`, then read what it printed.
3. JW only: put back personal bits from the Phase 0 files:
   - Add Zed changes back into the shared file only if they apply to both users.
   - Add personal CLAUDE lines **below the import line** in the real `~/.claude/CLAUDE.md`.
   - Keep `fish/conf.d/dotnetup.fish` as a real file in `~/.config/fish/conf.d/`.

TL only: delete `~/neovim-config`, the `~/.config/nvim` link, `~/dotfiles` (the Sin-cy clone) and `~/mermaid-skill` ([decision](issues/10-configs-outside-repo.md)).

## Phase 6: checks (both users, about 10 min)

- `ls -led /Users/Shared/{dotfiles,agents,agent-skills}` shows the `group:staff` ACL.
- Edit a file in `/Users/Shared/dotfiles` as JW, then edit it again as TL. Both edits work. `git status` works for both users.
- Open a new fish shell for each user. `brew --version` works for JW without a password. `brew install hello` changes the Brewfile, then `brew uninstall hello`.
- Run `claude` for each user. Change the model with `/model`. `~/.claude/settings.json` is **still a link**, and the global instructions load.
- Open Helix and Zed and save a setting. The links survive.

## Rollback

For any user: delete the new links, then `mv ~/.dotfiles.pre-shared ~/.dotfiles` (and the same for agents and `.agents`). Re-run the old links by hand. Anything moved aside is in `~/.config-backup-<date>/`.
Delete `*.pre-shared` and `~/.config-backup-*` after **2 quiet weeks**.
If permissions drift later, re-run `chmod -R +a "$ACE" /Users/Shared/<dir>`. It is safe to repeat.
