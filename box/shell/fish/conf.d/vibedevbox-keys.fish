# Installed as /etc/fish/conf.d/vibedevbox-keys.fish. Only keys Fish leaves
# unbound: Ctrl+F (accept the suggestion) and the rest keep their defaults.
# fzf adds Ctrl+R (history), Ctrl+T (files) and Alt+C (directories).
status is-interactive; or return

# Ctrl+G: go to a Git repository in your projects directory.
bind ctrl-g vibedevbox_project
bind -M insert ctrl-g vibedevbox_project
