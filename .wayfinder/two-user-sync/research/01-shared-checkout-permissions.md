# Research 01: shared checkout permissions on macOS

Ticket: [../issues/01-shared-checkout-permissions.md](../issues/01-shared-checkout-permissions.md)
Date: 2026-12-20. Machine: macOS 27.2.1 (Darwin 27.2.0), git 2.56.0, APFS, SIP enabled.

**Question.** How can two users (`thomaslucking` uid 501, `jobtrekwork` uid 502) share one git checkout at `/Users/Shared/dotfiles` so that both can edit, create and delete files and run git, without the permissions drifting?

**Short answer.** Put an **inheritable ACL** on the checkout root that grants both users (through `staff`) full rights, and do it *before* cloning into it. Set `core.sharedRepository=group` as a second safeguard. Add `safe.directory` to each user's global git config. The ACL is what stops drift: every new file inherits it at creation, whatever umask, owner or mode the program that writes it uses. A umask-only approach cannot do this, because some writers create files `0600`.

Legend: **[doc]** = primary documentation, **[src]** = upstream source code, **[exp]** = experiment run on this Mac in a scratch directory (`/private/tmp/claude-501/s/276933264674/scratchpad/acl`).

---

## 1. Current state of the machine

- `/Users/Shared` is `drwxrwxrwt root:wheel`. The sticky bit is set and the group is `wheel`. It has no BSD flags (`ls -lOd` shows `-`), so SIP does not protect it. **[exp]**
- Both users have primary group `staff` (gid 20) and are both in `admin`. **[exp: `id`]**
- Default shell umask is `022`. **[exp]**
- Time Machine includes `/Users/Shared` (`tmutil isexcluded`: `[Included]`). Spotlight indexing is enabled on `/`. **[exp]**

## 2. ACL compared with umask

### ACL (recommended)

- `chmod +a` adds ACL entries. `file_inherit` and `directory_inherit` make newly created files and subdirectories inherit the entry. The `delete_child`, `add_file` and `add_subdirectory` rights cover a directory's contents. Source: Apple `chmod(1)`, section "ACL MANIPULATION OPTIONS" (`man 1 chmod` on this machine; online copy: <https://ss64.com/mac/chmod.html>). **[doc]**
- `+a` merges with an existing entry for the same identity ("If the supplied entry refers to an identity already listed, the two entries are combined"). Re-running the same command is therefore idempotent. I confirmed this by running `chmod -R +a` twice. **[doc] [exp]**
- `chmod -R +a "<dir-style entry with inherit flags>"` works on a mixed tree. On files it keeps only the file-relevant rights (read, write, execute, delete, …) and drops the inherit flags. **[exp]**
- New files get the inherited entry. This holds for plain creates, for files that `cp` creates, and for a temp file created **inside** the tree and then `rename`d over the target (atomic save). **[exp]**
- A file `mv`'d into the tree **from elsewhere** on the same volume keeps its old (empty) ACL, because rename does not re-inherit. **[exp]** This is the main way drift can happen.
- `chmod 444` and other mode changes leave the ACL untouched. **[exp]**
- ACL entries take precedence over mode bits. With `user:thomaslucking deny read` on a file I own, mode `rw-r--r--`, reading it fails with EACCES. So an `allow` entry also grants access when the mode alone would not, for example on a `0600` file owned by the other user. **[exp]** (Apple's man page does not state the evaluation order outright. This is observed behaviour.)
- BSD group semantics: a new file takes its group from the parent directory, not from the creator's primary group. The scratch tree showed `wheel`, inherited from `/private/tmp`. Files directly under `/Users/Shared` would therefore be group `wheel`, so `chgrp staff` the root once. No setgid bit is needed. **[exp]**

### Umask (not recommended on its own)

- You would need `umask 002` in both users' fish config **and** in launchd, because GUI apps such as Zed launched from the Dock never read fish config. `launchctl config user umask 002` sets the umask for a user's launchd domain; it requires sudo and a reboot. Source: `launchctl(1)`, `config` subcommand. **[doc]** This changes the umask for **every** file that user creates anywhere, which is a wider blast radius than one directory.
- It still fails for writers that set an explicit mode. The Rust `tempfile` crate creates files `0600` ([tempfile `src/file/imp/unix.rs` L23](https://github.com/Stebalien/tempfile/blob/57a1a347d710c6a36f6abc1f355bdcc86b561e2e/src/file/imp/unix.rs#L23): `unwrap_or(0o600)`). Zed uses it for settings writes (§4). Umask can only remove bits, so the file stays `0600` and the other user is locked out. **[src] [exp: mkstemp+rename produced `-rw-------`, but the inherited ACL still granted staff rw]**

## 3. Git

- **`safe.directory`.** Git refuses to use a repository owned by someone other than the current user. `safe.directory` lists exceptions, "e.g. for intentionally shared repositories". It is honoured only in *protected* config (system, global or command line), never in the repo's own `.git/config`. Source: `git-config(1)` `safe.directory`, <https://git-scm.com/docs/git-config#Documentation/git-config.txt-safedirectory>. **[doc]** Each user therefore needs it in their own global config. A `~/.config/git/config` that is a symlink into the repo still counts as global scope.
  - Ownership is per path. The owner of the top-level dir and `.git` is whoever cloned it. Git rewrites files such as `index`, `HEAD`, refs and `config` through lock-file + rename, so their owner flips to whoever ran git last. That does not matter as long as the ACL covers both users.
- **`core.sharedRepository=group`** (alias `true`) makes "all the files and objects group-writable". Source: `git-config(1)` `core.sharedRepository` and `git-init(1)` `--shared`, <https://git-scm.com/docs/git-config#Documentation/git-config.txt-coresharedRepository>. **[doc]**
  - Observed: `.git/` dirs `drwxrwxr-x`, `index`/`HEAD`/refs `-rw-rw-r--`, objects `-r--r--r--` (loose objects are read-only by design), and no setgid bit on macOS. **[exp]**
  - It affects **only `.git/`**, not working-tree files, which are still written with the user's umask (`0644`). The ACL is what lets the other user edit working-tree files. **[exp]**
  - Git's own `chmod` calls do not strip the inherited ACL. **[exp]**
- Cloning **into** a directory that already carries the inheritable ACL gives every file in `.git/` and the working tree the ACL. **[exp]**

## 4. Editors and shells that save atomically

| Writer | What it does on save | Symlink kept? | Perms/ACL after save | Source |
|---|---|---|---|---|
| **Helix** buffer save (`atomic-save`, default on) | Resolves **one** level of symlink (`read_link`). If the target is a regular, single-link file, it **renames** it to `<name>*.bck` in the same dir, `File::create`s a new file, then `copy_metadata` copies mode and tries `chown(gid)`, then deletes the backup. For symlinks or hardlinks it copies the backup and writes in place instead. | Yes, it writes to the target. | New inode, owned by the saver, gets the dir's inherited ACL, and the mode is copied from the old file. Needs `add_file` + `delete_child` on the dir, which the ACL grants. | [helix-view/src/document.rs ~L1132-L1250](https://github.com/helix-editor/helix/blob/ffcec2edeb996a0169ca50e5d3e707cf1a1fb4b4/helix-view/src/document.rs#L1132-L1250), [helix-stdx/src/faccess.rs `copy_metadata` ~L70](https://github.com/helix-editor/helix/blob/ffcec2edeb996a0169ca50e5d3e707cf1a1fb4b4/helix-stdx/src/faccess.rs#L70) **[src]** |
| **Zed** buffer save (`Fs::save`) | `File::create(path)`: truncates and writes **in place**, following symlinks. | Yes | Same inode, so owner, mode and ACL are unchanged. | [crates/fs/src/fs.rs `save` ~L1157](https://github.com/zed-industries/zed/blob/424843ec7fd80495be12ed3d7daaa4f4dbc4dacf/crates/fs/src/fs.rs#L1157) **[src]** |
| **Zed** settings written by the UI (`settings.json`) | `canonicalize`s the settings path (resolving symlinks), then `atomic_write`: a `NamedTempFile` in the **real** parent dir, then `persist` (rename). | Yes, the symlink itself is left alone and the real file is replaced. | New inode, **mode `0600`** (tempfile default), owned by the saver. It inherits the dir ACL, so the other user keeps access **only because of the ACL**. | [settings_store.rs ~L574-L594](https://github.com/zed-industries/zed/blob/424843ec7fd80495be12ed3d7daaa4f4dbc4dacf/crates/settings/src/settings_store.rs#L574-L594), [fs.rs `atomic_write` ~L1112](https://github.com/zed-industries/zed/blob/424843ec7fd80495be12ed3d7daaa4f4dbc4dacf/crates/fs/src/fs.rs#L1112) **[src] [exp]** |
| **fish** universal variables (`fish_variables`) | `wrealpath` of the vars path, then `rewrite_via_temporary_file`: a temp file in the real dir, `fchown` to the original uid/gid (fails silently when not root and the uid differs), `set_permissions` to the original mode, then rename. | Yes | New inode, owned by the saver, mode preserved, ACL inherited. | [src/env_universal_common.rs ~L204](https://github.com/fish-shell/fish-shell/blob/7a130db998737277b551bb76e7b73e7f6ce8ce66/src/env_universal_common.rs#L204), [src/fs.rs `rewrite_via_temporary_file` ~L283-L310](https://github.com/fish-shell/fish-shell/blob/7a130db998737277b551bb76e7b73e7f6ce8ce66/src/fs.rs#L283) (comment cites fish issue #2355) **[src]** |

Conclusion: none of the three replaces a symlink with a regular file. All of them may create a **new inode owned by whoever saved**. The inherited ACL keeps that new file writable by the other user. Without the ACL, Zed's settings writes would lock the other user out.

Two more points about fish:
- `fish_variables` is per-user state (`fish_user_paths`, colours, abbreviations). It must **not** be shared. Do not symlink the whole `~/.config/fish` directory, or `fish_variables` lands in the shared checkout. Symlink `config.fish`, `conf.d/`, `functions/` and `completions/` individually, or `.gitignore` `fish_variables`.
- I did **not** verify how Claude Code writes `~/.claude/settings.json` and similar files. Symlink only static content (`CLAUDE.md`, `skills/`, `agents/`, maybe `settings.json`). Never share per-user state such as `projects/`, history or credentials. Confirm after a `/config` change that the symlink survived (`ls -l ~/.claude/settings.json`).

## 5. macOS-specific pitfalls

- **Sticky bit on `/Users/Shared`.** Only the owner (or root) can rename or delete `/Users/Shared/dotfiles` itself. Contents are unaffected. **[exp]**
- **Group `wheel`.** Anything created directly in `/Users/Shared` gets group `wheel` (BSD semantics). Run `chgrp staff` on the root. **[exp]**
- **SIP.** `/Users/Shared` is not SIP-restricted (no `restricted` flag). **[exp]** TCC folder protection covers `~/Desktop`, `~/Documents` and `~/Downloads`, not `/Users/Shared`. That comes from Apple's privacy-settings model; it was not re-tested here.
- **Time Machine** backs up `/Users/Shared`. **[exp]** It is harmless, but a Finder restore may restore old ACLs and owners. Re-run the fix command after any restore.
- **Spotlight** indexes the checkout, including `.git/`, which is noise but harmless. To exclude it, add the folder under System Settings → Spotlight → Search Privacy. Unverified whether this matters in practice.
- **Finder "Get Info → Apply to enclosed items…"** rewrites permissions recursively and can drop the custom entry. Don't use it here.
- **`mv` into the tree** from elsewhere skips inheritance (§2). Use `cp` (then delete the original), or re-run the fix command.

---

## Recommended setup (exact commands)

Run once, as **thomaslucking** (an admin; `sudo` only for the `chown`/`chgrp`). Fish syntax.

```fish
# 1. Create the root and give both users (group staff) an inheritable ACL BEFORE any files exist
sudo mkdir /Users/Shared/dotfiles
sudo chown thomaslucking:staff /Users/Shared/dotfiles
chmod 775 /Users/Shared/dotfiles
set -l ACE "group:staff allow list,add_file,search,delete,add_subdirectory,delete_child,readattr,writeattr,readextattr,writeextattr,readsecurity,writesecurity,read,write,append,execute,file_inherit,directory_inherit"
chmod +a $ACE /Users/Shared/dotfiles

# 2. Clone INTO it (so everything inherits), with a group-shared .git
git clone --config core.sharedRepository=group <remote-url> /Users/Shared/dotfiles
#   (existing checkout instead? `cp -R ~/.dotfiles/. /Users/Shared/dotfiles/` — cp, not mv —
#    then `git -C /Users/Shared/dotfiles config core.sharedRepository group`)

# 3. Each user, in their own global git config (or a shared config file that both include):
git config --global --add safe.directory /Users/Shared/dotfiles

# 4. Verify (both users): ACL present, git happy
ls -led /Users/Shared/dotfiles; ls -le /Users/Shared/dotfiles | head
git -C /Users/Shared/dotfiles status
```

Repair command for drift (idempotent; also safe after a Time Machine restore or an accidental `mv`):

```fish
chmod -R +a "group:staff allow list,add_file,search,delete,add_subdirectory,delete_child,readattr,writeattr,readextattr,writeextattr,readsecurity,writesecurity,read,write,append,execute,file_inherit,directory_inherit" /Users/Shared/dotfiles
```

Optional: if "everyone in `staff`" is too broad (every local user is in `staff`), create a dedicated group with `sudo dseditgroup -o create dotfiles; sudo dseditgroup -o edit -a thomaslucking -t user dotfiles; sudo dseditgroup -o edit -a jobtrekwork -t user dotfiles` and use `group:dotfiles` in the entry. On this Mac only the two users exist, so `staff` is fine.

Linking rules (input to tickets 04/05): symlink individual files or subdirectories (`~/.config/helix`, `~/.config/zed/settings.json`, `~/.config/fish/config.fish`, `conf.d`, `functions`, `~/.claude/CLAUDE.md`, `~/.claude/skills`). Do **not** link `~/.config/fish` as a whole (because of `fish_variables`), and do not link Claude Code state directories.

## Known pitfalls (summary)

1. `mv` from outside the tree skips ACL inheritance. Use `cp`, or run the repair command.
2. Without the ACL, Zed's settings writes create `0600` files that the other user cannot read. Umask cannot fix this.
3. Each user needs `safe.directory` in **global** config; the repo's `.git/config` is ignored for it.
4. `core.sharedRepository` covers only `.git/`, not working-tree files.
5. File owners flip to the last saver (Helix, fish, Zed settings, and git's lock-and-rename files). This is expected. Don't "fix" it with `chown -R`.
6. Sticky `/Users/Shared`: only the owner can rename or delete the `dotfiles` folder itself.
7. Files created directly under `/Users/Shared` get group `wheel`. Run `chgrp staff` on the root.
8. Don't share `fish_variables` or Claude Code state. Finder's "Apply to enclosed items" and Time Machine restores can undo the ACL.
9. Not verified: how Claude Code rewrites `~/.claude/settings.json` (whether it keeps the symlink). Check after the first `/config` change.
