# Shared checkout permissions on macOS

Type: research
Status: resolved
Blocked by: —

## Question

How do two users share one git checkout at `/Users/Shared/dotfiles` on macOS so that either user can edit, create and delete files, and run git, without the permissions drifting?

Cover:
- A group (`staff` or a new one) with an inheritable ACL (`chmod +a ... file_inherit,directory_inherit`), compared with a umask-based approach.
- Git: `safe.directory`, `core.sharedRepository=group`, and object file permissions.
- Editors and apps that save atomically (write a temp file, then rename). Do they replace symlinks or reset permissions? Helix, Zed and fish are the ones that matter.
- Pitfalls specific to macOS: SIP, `/Users/Shared` defaults, Time Machine, and Spotlight.

## Research

- Use an inheritable ACL (`chmod +a "group:staff allow …,file_inherit,directory_inherit"`) on `/Users/Shared/dotfiles`, set it *before* cloning into the directory, and run `chgrp staff` on it. A umask alone can't stop drift, because Zed's settings writes create `0600` files.
- Git: set `core.sharedRepository=group` (it covers `.git/` only). Each user also needs `safe.directory=/Users/Shared/dotfiles` in their **global** config.
- Helix, Zed and fish all write through symlinks. Helix, Zed settings writes and fish create new inodes owned by whoever saved, and those inodes inherit the directory ACL. Zed buffer saves write in place. Don't share `fish_variables` or Claude Code state.
- Main ways drift happens: `mv` into the tree (no inheritance), Finder "Apply to enclosed", and Time Machine restores. Repair with `chmod -R +a <same entry>`, which is idempotent.
- Details, sources and exact commands: [../research/01-shared-checkout-permissions.md](../research/01-shared-checkout-permissions.md)

## Answer

Resolved 2026-12-20 (research). Before cloning, give `/Users/Shared/dotfiles` an inheritable `group:staff` ACL. Clone with `core.sharedRepository=group`. Each user adds `safe.directory` to their global git config. Files moved in with `mv` and Time Machine restores lose the ACL; re-running `chmod -R +a` fixes it. Not verified: how Claude Code rewrites `settings.json`. Details and commands: [research/01-shared-checkout-permissions.md](../research/01-shared-checkout-permissions.md).
