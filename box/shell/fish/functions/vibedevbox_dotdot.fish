function vibedevbox_dotdot --description 'Expand .. into cd .., ... into cd ../.., and so on'
    echo cd (string repeat -n (math (string length -- $argv[1]) - 1) ../)
end
