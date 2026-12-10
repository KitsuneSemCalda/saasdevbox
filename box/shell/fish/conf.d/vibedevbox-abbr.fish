# Installed as /etc/fish/conf.d/vibedevbox-abbr.fish. Abbreviations expand when
# you press Space or Enter, so the history keeps the full command.
status is-interactive; or return

# A generated project's root.
abbr -a api-check 'cd api; and bin/checks'
abbr -a app-check 'cd app; and tool/checks'
abbr -a web-check 'cd web; and tool/checks'
abbr -a dev script/dev
abbr -a e2e script/e2e
abbr -a db vibedevbox-db
# The three steps: set a project up, research it, implement in it.
abbr -a vi-init 'vibedevbox init'
abbr -a vi-plan 'vibedevbox init --dry-run'
# Autonomous agents, only through the sandboxed runner: implementation and research.
abbr -a coprompt 'vibedevbox loop --agent codex'
abbr -a clprompt 'vibedevbox loop --agent claude'
abbr -a cor-prompt 'vibedevbox research --agent codex'
abbr -a clr-prompt 'vibedevbox research --agent claude'

# Git.
abbr -a g git
abbr -a gs 'git status -sb'
abbr -a gd 'git diff'
abbr -a gds 'git diff --staged'
abbr -a ga 'git add'
abbr -a gc 'git commit'
abbr -a gsw 'git switch'
abbr -a gl 'git log --oneline --graph --decorate -20'
abbr -a lg lazygit

# Files.
abbr -a ll 'eza -l --git --group-directories-first'
abbr -a la 'eza -la --git --group-directories-first'
abbr -a lt 'eza --tree --level=2 --git-ignore'
# .. is cd .., ... is cd ../.., and so on.
abbr -a vibedevbox_dotdot --regex '^\.\.+$' --function vibedevbox_dotdot

# The tmux session "main", created if it is not running.
abbr -a tm 'tmux new-session -A -s main'
