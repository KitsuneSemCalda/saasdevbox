# Installed as /etc/fish/conf.d/saasdevbox-abbr.fish. Abbreviations expand when
# you press Space or Enter, so the history keeps the full command.
status is-interactive; or return

# A generated project's root.
abbr -a api-check 'cd api; and bin/checks'
abbr -a app-check 'cd app; and tool/checks'
abbr -a web-check 'cd web; and tool/checks'
abbr -a dev script/dev
abbr -a e2e script/e2e
abbr -a db saasdevbox-db
# Autonomous agents, only through the sandboxed runner: implementation and research.
abbr -a coprompt 'saasdevbox loop --agent codex'
abbr -a clprompt 'saasdevbox loop --agent claude'
abbr -a cor-prompt 'saasdevbox research --agent codex'
abbr -a clr-prompt 'saasdevbox research --agent claude'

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
abbr -a saasdevbox_dotdot --regex '^\.\.+$' --function saasdevbox_dotdot

# The tmux session "main", created if it is not running.
abbr -a tm 'tmux new-session -A -s main'
