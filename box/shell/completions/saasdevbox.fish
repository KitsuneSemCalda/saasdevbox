complete -c saasdevbox -f
complete -c saasdevbox -n __fish_use_subcommand -a new -d 'create a project'
complete -c saasdevbox -l help
complete -c saasdevbox -l version
complete -c saasdevbox -n '__fish_seen_subcommand_from new' -l dir -r -a '(__fish_complete_directories)'
complete -c saasdevbox -n '__fish_seen_subcommand_from new' -l database -x -a 'postgresql mysql'
complete -c saasdevbox -n '__fish_seen_subcommand_from new' -l android
complete -c saasdevbox -n '__fish_seen_subcommand_from new' -l windows
complete -c saasdevbox -n '__fish_seen_subcommand_from new' -l web
complete -c saasdevbox -n '__fish_seen_subcommand_from new' -l answers -r -F
complete -c saasdevbox -n '__fish_seen_subcommand_from new' -l no-input
complete -c saasdevbox -n '__fish_seen_subcommand_from new' -l verbose
complete -c saasdevbox -n __fish_use_subcommand -a loop -d 'run an agent in the sandbox'
complete -c saasdevbox -n '__fish_seen_subcommand_from loop' -l agent -x -a 'claude codex'
complete -c saasdevbox -n '__fish_seen_subcommand_from loop' -l scope -x -a 'api app'
complete -c saasdevbox -n '__fish_seen_subcommand_from loop' -l max-iterations -x
complete -c saasdevbox -n '__fish_seen_subcommand_from loop' -l max-minutes -x
complete -c saasdevbox -n '__fish_seen_subcommand_from loop' -l fresh
complete -c saasdevbox -n '__fish_seen_subcommand_from loop' -l auth -x -a 'auto host box key'
complete -c saasdevbox -n __fish_use_subcommand -a research -d 'research in the sandbox, into .knowledge-library'
complete -c saasdevbox -n '__fish_seen_subcommand_from research' -l agent -x -a 'claude codex'
complete -c saasdevbox -n '__fish_seen_subcommand_from research' -l allow-host -x
complete -c saasdevbox -n '__fish_seen_subcommand_from research' -l max-iterations -x
complete -c saasdevbox -n '__fish_seen_subcommand_from research' -l max-minutes -x
complete -c saasdevbox -n '__fish_seen_subcommand_from research' -l fresh
complete -c saasdevbox -n '__fish_seen_subcommand_from research' -l auth -x -a 'auto host box key'
complete -c saasdevbox -n __fish_use_subcommand -a init -d 'bring the method to an existing repository'
complete -c saasdevbox -n '__fish_seen_subcommand_from init' -l answers -r -F
complete -c saasdevbox -n '__fish_seen_subcommand_from init' -l no-input
