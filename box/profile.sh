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
# The box's own state (databases, agent logins and memory, loop runs). A home from
# before the rename to VibeDevBox keeps it in ~/.saasdevbox, which stays in use;
# generated projects read this variable. See docs/decisions/0024-vibedevbox-rename.md.
# Always from this HOME: a value inherited from the host or from a shell with
# another HOME would point at someone else's databases.
VIBEDEVBOX_STATE=$HOME/.vibedevbox
[ -e "$VIBEDEVBOX_STATE" ] || [ ! -d "$HOME/.saasdevbox" ] || VIBEDEVBOX_STATE=$HOME/.saasdevbox
export VIBEDEVBOX_STATE

# The host's Git settings are mounted read-only (decision 0027). Git reads them
# through this file of the box home and writes `--global` settings here.
export GIT_CONFIG_GLOBAL=$HOME/.config/vibedevbox/gitconfig
[ -e "$GIT_CONFIG_GLOBAL" ] || { mkdir -p "${GIT_CONFIG_GLOBAL%/*}" &&
  printf '[include]\n\tpath = ~/.config/git/config\n\tpath = ~/.gitconfig\n' >"$GIT_CONFIG_GLOBAL"; }
# The box shares /tmp with the host: without its own socket directory, `tmux` here
# would talk to the host's server and open panes outside the box.
export TMUX_TMPDIR="$VIBEDEVBOX_STATE/tmux"
mkdir -p -m 700 "$TMUX_TMPDIR" 2>/dev/null
case ${TMUX:-} in "$TMUX_TMPDIR"/*) ;; *) unset TMUX TMUX_PANE ;; esac
