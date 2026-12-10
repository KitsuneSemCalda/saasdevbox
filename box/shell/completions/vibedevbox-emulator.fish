complete -c vibedevbox-emulator -f
complete -c vibedevbox-emulator -n __fish_use_subcommand -a 'start stop status'
complete -c vibedevbox-emulator -n '__fish_seen_subcommand_from start stop status' -l ios -d 'isim instead of Android'
complete -c vibedevbox-emulator -n '__fish_seen_subcommand_from start' -l headless
