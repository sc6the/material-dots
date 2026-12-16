function graph_colors
    set -l config "$__fish_config_dir/../graph-rice/current"
    set -l generation (path resolve "$config" 2>/dev/null)
    if set -q graph_generation; and test "$graph_generation" = "$generation"
        return
    end
    set -g graph_generation "$generation"
    if test -r "$config/fish"
        while read -l role value
            set -g "graph_$role" "$value"
        end < "$config/fish"
    else
        set -g graph_accent blue
        set -g graph_muted brblack
        set -g graph_danger red
        set -g graph_second magenta
        set -g graph_ink black
        set -g graph_green green
        set -g graph_gold yellow
    end
    set -g fish_color_normal $graph_ink
    set -g fish_color_command $graph_accent
    set -g fish_color_param $graph_ink
    set -g fish_color_error $graph_danger
    set -g fish_color_quote $graph_green
    set -g fish_color_operator $graph_second
    set -g fish_color_comment $graph_muted
    set -g fish_color_autosuggestion $graph_muted
    set -g fish_color_end $graph_gold
    set -g fish_color_option $graph_second
    if string match -q 'foot*' -- "$TERM"; and not set -q SSH_TTY; and test -r "$config/foot.osc"; and isatty stdout
        command cat "$config/foot.osc"
    end
end
