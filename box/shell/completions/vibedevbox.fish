complete -c vibedevbox -f
complete -c vibedevbox -n __fish_use_subcommand -a init -d 'create, set up, migrate, update or check a project'
complete -c vibedevbox -l help
complete -c vibedevbox -l version
complete -c vibedevbox -n '__fish_seen_subcommand_from init' -a '(__fish_complete_directories)'
complete -c vibedevbox -n '__fish_seen_subcommand_from init' -l dry-run -d 'show the plan; write nothing'
complete -c vibedevbox -n '__fish_seen_subcommand_from init' -l answers -r -F
complete -c vibedevbox -n '__fish_seen_subcommand_from init' -l no-input
complete -c vibedevbox -n '__fish_seen_subcommand_from init' -l as -x -a 'create initialize'
complete -c vibedevbox -n '__fish_seen_subcommand_from init' -l no-form -d 'set up only the framework, no generated stack'
complete -c vibedevbox -n '__fish_seen_subcommand_from init' -l database -x -a 'postgresql mysql'
complete -c vibedevbox -n '__fish_seen_subcommand_from init' -l android
complete -c vibedevbox -n '__fish_seen_subcommand_from init' -l windows
complete -c vibedevbox -n '__fish_seen_subcommand_from init' -l web
complete -c vibedevbox -n '__fish_seen_subcommand_from init' -l verbose
complete -c vibedevbox -n __fish_use_subcommand -a loop -d 'run an agent in the sandbox'
complete -c vibedevbox -n '__fish_seen_subcommand_from loop' -l agent -x -a 'claude codex'
complete -c vibedevbox -n '__fish_seen_subcommand_from loop' -l scope -x -a 'api app web'
complete -c vibedevbox -n '__fish_seen_subcommand_from loop' -l max-iterations -x
complete -c vibedevbox -n '__fish_seen_subcommand_from loop' -l max-minutes -x
complete -c vibedevbox -n '__fish_seen_subcommand_from loop' -l fresh
complete -c vibedevbox -n '__fish_seen_subcommand_from loop' -l auth -x -a 'auto host box key'
complete -c vibedevbox -n __fish_use_subcommand -a research -d 'research in the sandbox, into .knowledge-library'
complete -c vibedevbox -n '__fish_seen_subcommand_from research' -l agent -x -a 'claude codex'
complete -c vibedevbox -n '__fish_seen_subcommand_from research' -l allow-host -x
complete -c vibedevbox -n '__fish_seen_subcommand_from research' -l max-iterations -x
complete -c vibedevbox -n '__fish_seen_subcommand_from research' -l max-minutes -x
complete -c vibedevbox -n '__fish_seen_subcommand_from research' -l fresh
complete -c vibedevbox -n '__fish_seen_subcommand_from research' -l auth -x -a 'auto host box key'
