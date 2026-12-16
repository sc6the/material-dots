function fish_prompt
    set -l exit_code $status
    graph_colors
    set -l previous_color $graph_accent
    if test $exit_code -ne 0
        set previous_color $graph_danger
    end
    set_color $graph_accent
    printf '󰉋  '
    set_color $graph_ink --bold
    printf '%s' (prompt_pwd)
    set_color $graph_second
    printf '%s' (fish_git_prompt '   %s')
    if set -q CMD_DURATION; and test "$CMD_DURATION" -ge 900
        set_color $graph_muted
        printf '  %sms' $CMD_DURATION
    end
    set_color $previous_color
    if test $exit_code -ne 0
        printf ' [%s]' $exit_code
    end
    printf '  ─▸ '
    set_color normal
end
