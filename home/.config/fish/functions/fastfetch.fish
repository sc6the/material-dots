function fastfetch --description 'Display the Graph desktop readout'
    if not set -q argv[1]; or contains -- "$argv[1]" --animate --greeting --once
        command "$HOME/.local/bin/graph-fetch" $argv
    else
        command fastfetch $argv
    end
end
