complete -c saasdevbox-db -f
complete -c saasdevbox-db -n __fish_use_subcommand -a 'start stop status instance exists create drop'
complete -c saasdevbox-db -n 'test (count (commandline -opc)) = 2' -a 'postgresql mysql'
