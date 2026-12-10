# Installed as /etc/fish/conf.d/saasdevbox.fish. Fish is the box's interactive
# interface only: scripts and CI stay in Bash.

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
    set -gx TMUX_TMPDIR $HOME/.saasdevbox/tmux
    mkdir -p -m 700 $TMUX_TMPDIR
    string match -q -- "$TMUX_TMPDIR/*" "$TMUX"; or set -e TMUX TMUX_PANE
end

if status is-interactive
    # Your own starship.toml or STARSHIP_CONFIG wins over the box's prompt.
    if not set -q STARSHIP_CONFIG; and not test -f $HOME/.config/starship.toml
        set -gx STARSHIP_CONFIG /etc/saasdevbox/starship.toml
    end
    starship init fish | source
    zoxide init fish | source
    fzf --fish | source
    # Tools mise installs for a project come before the box's own; with none
    # installed, the box's Ruby and Flutter are used.
    mise activate fish | source

    # Run these from a generated project's root.
    abbr -a api-check 'cd api; and bin/checks'
    abbr -a app-check 'cd app; and tool/checks'
    abbr -a dev script/dev
    abbr -a e2e script/e2e
    abbr -a db saasdevbox-db
    # Autonomous agents, only through the sandboxed loop.
    abbr -a coprompt 'saasdevbox loop --agent codex'
    abbr -a clprompt 'saasdevbox loop --agent claude'
end
