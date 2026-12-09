complete -c saasdevbox-emulator -f
complete -c saasdevbox-emulator -n __fish_use_subcommand -a 'start stop status'
complete -c saasdevbox-emulator -n '__fish_seen_subcommand_from start stop status' -l ios -d 'isim instead of Android'
complete -c saasdevbox-emulator -n '__fish_seen_subcommand_from start' -l headless
