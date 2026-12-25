function material_colors
    set -l config "$__fish_config_dir/../material-rice/current"
    set -l generation (path resolve "$config" 2>/dev/null)
    if set -q material_generation; and test "$material_generation" = "$generation"
        return
    end
    set -g material_generation "$generation"
    if test -r "$config/fish"
        while read -l role value
            set -g "material_$role" "$value"
        end < "$config/fish"
    else
        set -g material_accent blue
        set -g material_muted brblack
        set -g material_danger red
        set -g material_second magenta
        set -g material_ink black
        set -g material_green green
        set -g material_gold yellow
    end
    set -g fish_color_normal $material_ink
    set -g fish_color_command $material_accent
    set -g fish_color_param $material_ink
    set -g fish_color_error $material_danger
    set -g fish_color_quote $material_green
    set -g fish_color_operator $material_second
    set -g fish_color_comment $material_muted
    set -g fish_color_autosuggestion $material_muted
    set -g fish_color_end $material_gold
    set -g fish_color_option $material_second
    if string match -q 'foot*' -- "$TERM"; and not set -q SSH_TTY; and test -r "$config/foot.osc"; and isatty stdout
        command cat "$config/foot.osc"
    end
end
