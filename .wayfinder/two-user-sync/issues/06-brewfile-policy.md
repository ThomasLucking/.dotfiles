# Brewfile policy

Type: grilling
Status: resolved
Blocked by: —

## Question

Both users share one Homebrew, so they always have the same packages. Should a `Brewfile` still live in the repo for rebuilding the machine? If so, how does it stay current: a manual `brew bundle dump --force`, a fish function wrapping `brew install`, or a periodic job? And do you want `brew bundle cleanup` used to remove experiments?

## Answer

Resolved 2026-12-20 (grilling with Thomas).
- **Brewfile as a snapshot:** `/Users/Shared/dotfiles/Brewfile` records what's installed (about 84 top-level formulae, 17 casks and 16 taps today). It's used only to rebuild this Mac or set up a new one, never to drive installs day to day.
- **Auto-dump:** one shared fish function, `brew`, wraps the real binary. After `install`, `uninstall`, `tap` or `untap` it runs `brew bundle dump --force --file=/Users/Shared/dotfiles/Brewfile`. For `jobtrekwork` the same function first goes through `sudo -u thomaslucking`, which merges this with the sudo-alias decision into one function in the shared fish config. The function detects the user with `whoami`.
- **Cleanup:** never automatic. Nobody runs `brew bundle cleanup`, and experiments get uninstalled by hand.
