# Cutover order

Type: grilling
Status: resolved
Blocked by: 08, 09, 10

## Question

What are the exact ordered steps, and who does each one (as which user), to get from today (two clones each per user, real folders in TL's `~/.config`, two `agents` clones, per-user `~/.agents`) to the decided end state? The end state is the shared `/Users/Shared/{dotfiles,agents,agent-skills}`, `link.sh`, the brew wrapper with the Brewfile, and the sudoers rule. The steps must not lose uncommitted work or the Raycast token rotation. They should also include a way back for each step, and the README rewrite. The output is the ready-to-run spec named in the Destination.

## Answer

Resolved 2026-12-20 (grilling with Thomas). The ready-to-run spec is **[SPEC.md](../SPEC.md)**, with 6 phases plus rollback, about 1.5–2 hours. Decisions made in this ticket:
- **Raycast token:** rotate only. No history rewrite and no force-push.
- **JW steps:** run from TL's terminal with `sudo -u jobtrekwork -i` while JW is logged out.
- **Rollback:** rename the old clones to `*.pre-shared`, and delete them after 2 quiet weeks.
- **btop:** `save_config_on_exit = false` in the shared config.
