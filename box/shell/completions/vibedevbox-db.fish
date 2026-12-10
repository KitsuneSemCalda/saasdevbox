complete -c vibedevbox-db -f
complete -c vibedevbox-db -n __fish_use_subcommand -a 'start stop status instance exists create drop'
complete -c vibedevbox-db -n 'test (count (commandline -opc)) = 2' -a 'postgresql mysql'
