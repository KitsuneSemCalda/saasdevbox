# Distrobox forwards the host environment, so keep host Ruby settings and shims
# from shadowing the tools installed in the box.
unset GEM_HOME GEM_PATH RUBYLIB RUBYOPT BUNDLE_GEMFILE BUNDLE_PATH BUNDLE_APP_CONFIG
# Same for database settings: the box uses its own servers.
unset PGHOST PGPORT PGUSER PGPASSWORD PGDATABASE DATABASE_URL DB_HOST DB_PASSWORD TEST_DATABASE
export GEM_HOME="$HOME/.gems/ruby-4.0"
export PATH="$GEM_HOME/bin:/opt/flutter/bin:/usr/local/bin:$PATH"
export CHROME_EXECUTABLE=/usr/bin/chromium
