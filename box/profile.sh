# Distrobox forwards the host environment, so keep host Ruby settings and shims
# from shadowing the tools installed in the box.
unset GEM_HOME GEM_PATH RUBYLIB RUBYOPT BUNDLE_GEMFILE BUNDLE_PATH BUNDLE_APP_CONFIG
# Same for database settings: the box uses its own servers.
unset PGHOST PGPORT PGUSER PGPASSWORD PGDATABASE DATABASE_URL DB_HOST DB_PASSWORD TEST_DATABASE
export GEM_HOME="$HOME/.gems/ruby-4.0"
export PATH="$GEM_HOME/bin:/opt/flutter/bin:/usr/local/go/bin:$HOME/go/bin:/usr/local/bin:$PATH"
export GOTOOLCHAIN=local
export CHROME_EXECUTABLE=/usr/bin/chromium
# Emacs in the terminal is the box's editor, for Git and every other tool.
export EDITOR="emacs -nw" VISUAL="emacs -nw"
case :$PATH: in *":$HOME/.config/emacs/bin:"*) ;; *) PATH="$PATH:$HOME/.config/emacs/bin" ;; esac
# The box shares /tmp with the host: without its own socket directory, `tmux` here
# would talk to the host's server and open panes outside the box.
export TMUX_TMPDIR="$HOME/.saasdevbox/tmux"
mkdir -p -m 700 "$TMUX_TMPDIR" 2>/dev/null
case ${TMUX:-} in "$TMUX_TMPDIR"/*) ;; *) unset TMUX TMUX_PANE ;; esac
