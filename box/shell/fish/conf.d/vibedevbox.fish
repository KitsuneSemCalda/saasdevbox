# Installed as /etc/fish/conf.d/vibedevbox.fish: environment and tools.
# Abbreviations and key bindings are in the vibedevbox-*.fish files next to it.
# Fish is the box's interactive interface only: scripts and CI stay in Bash.
# A file of the same name in ~/.config/fish/conf.d/ replaces any of them.

# Fish does not read /etc/profile.d, so a login shell repeats profile.sh here and
# takes PATH from a login Bash (which also has Java's directory).
# test/shell_test.sh compares the two.
if status is-login
    set -e GEM_HOME GEM_PATH RUBYLIB RUBYOPT BUNDLE_GEMFILE BUNDLE_PATH BUNDLE_APP_CONFIG
    set -e PGHOST PGPORT PGUSER PGPASSWORD PGDATABASE DATABASE_URL DB_HOST DB_PASSWORD TEST_DATABASE
    set -gx GEM_HOME $HOME/.gems/ruby-4.0
    set -gx PATH (bash -lc 'printf %s "$PATH"' | string split :)
    set -gx CHROME_EXECUTABLE /usr/bin/chromium
    set -gx GOTOOLCHAIN local
    set -gx EDITOR "emacs -nw"
    set -gx VISUAL "emacs -nw"
    # The box's state, always from this HOME; a home from before the rename keeps
    # ~/.saasdevbox (see profile.sh).
    set -gx VIBEDEVBOX_STATE $HOME/.vibedevbox
    if not test -e $VIBEDEVBOX_STATE; and test -d $HOME/.saasdevbox
        set -gx VIBEDEVBOX_STATE $HOME/.saasdevbox
    end
    set -gx TMUX_TMPDIR $VIBEDEVBOX_STATE/tmux
    # The host's Git settings, read-only, through a file of the box home (see profile.sh).
    set -gx GIT_CONFIG_GLOBAL $HOME/.config/vibedevbox/gitconfig
    if not test -e $GIT_CONFIG_GLOBAL
        mkdir -p (path dirname $GIT_CONFIG_GLOBAL)
        printf '[include]\n\tpath = ~/.config/git/config\n\tpath = ~/.gitconfig\n' >$GIT_CONFIG_GLOBAL
    end
    mkdir -p -m 700 $TMUX_TMPDIR
    string match -q -- "$TMUX_TMPDIR/*" "$TMUX"; or set -e TMUX TMUX_PANE
end

if status is-interactive
    # Your own starship.toml or STARSHIP_CONFIG wins over the box's prompt.
    if not set -q STARSHIP_CONFIG; and not test -f $HOME/.config/starship.toml
        set -gx STARSHIP_CONFIG /etc/vibedevbox/starship.toml
    end
    starship init fish | source
    zoxide init fish | source
    fzf --fish | source
    # Tools mise installs for a project come before the box's own; with none
    # installed, the box's Ruby and Flutter are used.
    mise activate fish | source

    set -g fish_greeting
    # The terminal's own colors, as the prompt and tmux use them; cyan is the accent.
    set -q FZF_DEFAULT_OPTS; or set -gx FZF_DEFAULT_OPTS \
        '--layout=reverse --height=40% --border=rounded --info=inline-right' \
        '--color=border:bright-black,prompt:cyan,pointer:cyan,marker:green,hl:cyan,hl+:cyan'
    set -q BAT_THEME; or set -gx BAT_THEME ansi
end
