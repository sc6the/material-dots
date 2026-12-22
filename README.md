# Material dots

A dark Niri desktop for CachyOS with a Quickshell bar, translucent panels,
and a palette derived from your wallpaper. The config and commands use the Graph name.

## Screenshots

![Material desktop with Skirk’s Astral Dance](screenshots/skirks-astral-dance.png)

### Mascot and command dock

Click the kaomoji in the center of the bar to pin the command dock. Choose
**Mascot** to open the picker and switch between Cat, Bunny, Bear, and Classic.

![Command dock below the mascot](screenshots/mascot-dock.png)
![Mascot picker with the four available characters](screenshots/mascot-menu.png)

### Wallpaper variants

The shell adapts its colors to each wallpaper. The captures use
[Skirk’s Astral Dance](https://motionbgs.com/skirks-astral-dance),
[Hanzo Underwater](https://motionbgs.com/hanzo-underwater), and
[Lan Yan](https://motionbgs.com/lan-yan-genshin-impact) from Motion Backgrounds.

| Hanzo Underwater | Lan Yan |
| --- | --- |
| ![Blue desktop palette](screenshots/hanzo-underwater.png) | ![Green desktop palette](screenshots/lan-yan-genshin-impact.png) |

### Thunar

![Thunar with the wallpaper-derived GTK colors](screenshots/thunar.png)

## Install

Run from the checkout as your regular user.

```sh
./install.sh --dry-run
./install.sh
~/.local/bin/graph-theme apply /path/to/your/wallpaper
```

The installer copies the `home/` tree into standard paths under `$HOME` and
leaves unrelated files alone. Before replacing a file or symlink it preserves
the old entry at the same relative path inside the backup directory printed
during installation. To restore a file, copy its backup to the original path.

The session assumes Niri with background effects, Quickshell, Python 3, FFmpeg,
Foot, Fish, Fastfetch, Rofi, Thunar, and Mako. The DotMatrix Mono Icons font is
included: [DotMatrix](https://github.com/Gissio/font_DotMatrix) with matching
dotted icons, under the SIL Open Font License. Run `fc-cache -f` after
installing. FiraCode Nerd Font Mono is the fallback. Session actions use wlogout and gtklock, with swaylock as a fallback.
Audio, media, backlight, and
network controls use `wpctl`, `playerctl`, `brightnessctl`, and `nmcli`.
GTK uses Adwaita dark and the Capitaine cursor theme. The dock uses MPRIS
for media controls. Its Open Audio action uses `mpv` and `mpv-mpris`.
Animated wallpapers use `qt6-multimedia` and `qt6-multimedia-ffmpeg` on
CachyOS. btop and eza are optional.
Super + Shift + S uses a separately installed `~/.local/bin/omasnap`, built from
[omasnap-niri](https://github.com/sc6the/omasnap-niri).

## Desktop controls

Click the volume indicator for volume and brightness sliders. The command dock
has a seek slider, track and artwork display, playback controls, and a picker
for local audio files. If several media players are open, use the player switch
button to choose which one the dock controls.

| Input | Action |
| --- | --- |
| Hover the centered kaomoji | Open the command dock, media player, and quick actions |
| Capture in the dock | Start Niri’s screenshot selector |
| Click the centered kaomoji | Pin or unpin the dock |
| Super + D | Applications |
| Super + Ctrl + W | Windows |
| Super + Shift + W | Wallpaper gallery |
| Super + Shift + P | Session options |
| Ctrl + Alt + Delete | System monitor |

The gallery has three tabs.

- **Library** browses local wallpapers. Add files under `~/Pictures/Wallpapers`
  or select Open File in the gallery to copy the file into
  `~/Pictures/Wallpapers/Imported` and apply it.
- **Wallhaven** searches and previews public SFW images. Download & Apply saves
  a full-size image under `~/Pictures/Wallpapers/Wallhaven` and applies its
  palette. No account or API key is required.
- **Motion** browses local MP4, WebM, MKV, MOV, M4V, and GIF files and links to
  [Mixkit loops](https://mixkit.co/free-stock-video/loop/) and
  [Pexels loops](https://www.pexels.com/search/videos/loop/). Motion wallpapers
  play silently. Use Pause Motion to
  switch to the still poster for the rest of the session.
`GRAPH_WALLPAPERS` adds a collection directory. To change the wallpaper from a
script, use `graph-theme apply /path/to/image.png`. Source images are sampled
with FFmpeg. Palette roles and contrast corrections live in `graph-theme`.
The templates under `~/.config/graph-rice/templates` produce the component
files and the generated palette is available under
`~/.config/graph-rice/current`.

The wallpaper, Quickshell, Niri, and Mako update during a wallpaper switch.
New Foot windows read the full palette. Existing Foot windows running local
Fish update their ANSI and background colors when they reach the next prompt.
Reopen an existing GTK app, Rofi, wlogout, or btop to reread its generated
theme. Choose **Mascot** in the command dock to set the kaomoji and Fastfetch
portrait. The picker includes Cat, Bunny, Bear, and Classic.
The Fish greeting shows your name, a kaomoji, and the local date and time
with English weekday and month names. Set `GRAPH_QUIET=1` to skip it.
Run `ff` for the animated mascot and system readout in your wallpaper colors.
Press Enter or Ctrl+C to return to the shell, or run `ff --once` for a single
frame. Piped output uses the matching ASCII drawing.

## Thunar

Thunar uses the included GTK 3 theme and its dedicated sidebar and file-view
styles. Restart Thunar after switching wallpapers to pick up the palette.
