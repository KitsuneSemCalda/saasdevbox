function vibedevbox_project --description 'Pick a Git repository in your projects directory and go there'
    set -l dir (vibedevbox-projects | fzf --prompt 'project> ' --preview 'git -C {} log --oneline --color=always -15')
    and cd $dir
    commandline -f repaint
end
