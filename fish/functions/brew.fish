# One shared Homebrew (/opt/homebrew, owned by thomaslucking) for both users.
# Other users run it as thomaslucking (sudoers: /etc/sudoers.d/brew), and installs keep the Brewfile snapshot current.
function brew --wraps brew --description 'shared Homebrew + Brewfile snapshot'
    set -l run /opt/homebrew/bin/brew
    test (whoami) = thomaslucking; or set run sudo -Hu thomaslucking /opt/homebrew/bin/brew
    $run $argv
    set -l rc $status
    if test $rc -eq 0; and contains -- "$argv[1]" install uninstall remove rm reinstall tap untap
        # Homebrew's own tools first: a stale ~/.local/bin/uv breaks 'bundle dump'
        env PATH=/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin $run bundle dump --force --file=/Users/Shared/dotfiles/Brewfile
    end
    return $rc
end
