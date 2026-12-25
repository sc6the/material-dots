function fish_prompt
    set -l exit_code $status
    material_colors
    set -l previous_color $material_accent
    if test $exit_code -ne 0
        set previous_color $material_danger
    end
    set_color $material_accent
    printf '󰉋  '
    set_color $material_ink --bold
    printf '%s' (prompt_pwd)
    set_color $material_second
    printf '%s' (fish_git_prompt '   %s')
    if set -q CMD_DURATION; and test "$CMD_DURATION" -ge 900
        set_color $material_muted
        printf '  %sms' $CMD_DURATION
    end
    set_color $previous_color
    if test $exit_code -ne 0
        printf ' [%s]' $exit_code
    end
    printf '  ─▸ '
    set_color normal
end
