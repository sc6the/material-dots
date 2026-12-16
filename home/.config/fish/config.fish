if test -r /usr/share/cachyos-fish-config/cachyos-config.fish
    source /usr/share/cachyos-fish-config/cachyos-config.fish
end
fish_add_path "$HOME/.local/bin"

source "$__fish_config_dir/functions/fish_greeting.fish"

alias ff fastfetch
alias neofetch fastfetch
alias nf fastfetch
alias c clear
if type -q eza
    alias ls 'eza --group-directories-first --icons=auto'
end
