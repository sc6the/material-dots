function fish_greeting
    material_colors
    if set -q MATERIAL_QUIET; or not isatty stdout
        return
    end

    set -l now (string split '|' -- (LC_ALL=C date '+%H|%A · %d %B · %H:%M'))
    set -l face '(=^･ω･^=)'
    if test "$now[1]" -lt 6
        set face '(－ω－) zzZ'
    else if test "$now[1]" -lt 12
        set face '(˶ᵔ ᵕ ᵔ˶)'
    else if test "$now[1]" -ge 18
        set face '(｡•̀ᴗ-)✧'
    end

    set_color $material_accent
    printf '┌─  󰆍  %s  ──  %s\n' (string upper -- "$USER") "$face"
    set_color $material_muted
    printf '└─  %s\n\n' "$now[2]"
    set_color normal
end
