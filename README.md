# Material dots

A dark Niri desktop for CachyOS with a Quickshell bar at the bottom, borderless
translucent panels with soft shadows, and a palette derived from your wallpaper.

## Screenshots

![Material desktop with Skirk’s Astral Dance](screenshots/skirks-astral-dance.png)

### Mascot and command dock

Click the kaomoji in the center of the bar to pin the command dock. Choose
the cat button to open the picker and switch between Cat, Bunny, Bear, Classic,
Elephant, Sheep, Dog, and Ghost.

![Command dock above the mascot](screenshots/mascot-dock.png)
![Mascot picker with the eight available characters](screenshots/mascot-menu.png)

### Fonts

The Aa button next to it switches the font of the whole desktop, along with the
symbols on the session screen.

![Font picker with the eight font packs](screenshots/font-menu.png)

### Fetch

`ff` shows the mascot you picked as animated pixel art beside the system readout,
in your wallpaper colors. Each one has its own little story.

![All eight pixel art mascots, animated](screenshots/fetch-mascots.gif)
![Six of the mascots in Foot with the system readout](screenshots/fetch.png)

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
~/.local/bin/material-theme apply /path/to/your/wallpaper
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
Super + C and Super + V use `wtype`.
Super + Shift + S uses a separately installed `~/.local/bin/omasnap`, built from
[omasnap-niri](https://github.com/sc6the/omasnap-niri).

### Font packs

DotMatrix is the default and the only bundled pack. The others appear in the
picker but need their fonts installed:

```sh
sudo pacman -S ttf-bigblueterminal-nerd ttf-3270-nerd ttf-space-mono-nerd \
    ttf-victor-mono-nerd ttf-jetbrains-mono-nerd ttf-fantasque-nerd
```

Departure uses DepartureMono from the
[Nerd Fonts releases](https://github.com/ryanoasis/nerd-fonts/releases).
Switch from a script with `material-theme font "Space Mono"`. The packs are listed in
`~/.config/material-rice/fonts.json`. Running programs may need a restart to pick up
a new font.

### Typing animation

The mascot reacts while you type. By default it only sees that some key was
pressed, so shortcuts set it off too. An optional system service ignores Super,
Ctrl, and anything pressed with them:

```sh
sudo ~/.config/material-rice/typing/install.sh
```

The service has to read keyboard events to tell the keys apart. It publishes only
a running count in `/run/material-typing/count`, never which keys were pressed, and
runs as an unprivileged user without network access. The script also installs `wtype`.

## Desktop controls

Hover the volume indicator for volume and brightness sliders. Wi-Fi, battery,
tray, and notifications open the same way. Click an icon to keep its menu open.

The command dock has shortcuts for files, windows, wallpapers, and controls, and
launches LibreWolf, Vesktop, Spotify (`spotify-launcher`), and btop. Edit the
list in `MaterialBar.qml` to use other apps. The dock
has a seek slider, track and artwork display, playback controls, and a picker
for local audio files. If several media players are open, use the player switch
button to choose which one the dock controls.

| Input | Action |
| --- | --- |
| Hover the centered kaomoji | Open the command dock, media player, and quick actions |
| Click the centered kaomoji | Pin or unpin the dock |
| Super + D | Applications |
| Super + C, Super + V | Copy and paste, in terminals too |
| Super + Shift + D | Show the desktop on this workspace, or bring its windows back |
| Super + Shift + C | Center the column |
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
`MATERIAL_WALLPAPERS` adds a collection directory. To change the wallpaper from a
script, use `material-theme apply /path/to/image.png`. Source images are sampled
with FFmpeg. Palette roles and contrast corrections live in `material-theme`.
The templates under `~/.config/material-rice/templates` produce the component
files and the generated palette is available under
`~/.config/material-rice/current`.

The wallpaper, Quickshell, Niri, and Mako update during a wallpaper switch.
New Foot windows read the full palette. Existing Foot windows running local
Fish update their ANSI and background colors when they reach the next prompt.
Reopen an existing GTK app, Rofi, wlogout, or btop to reread its generated
theme. Use the cat button in the command dock to set the kaomoji and Fastfetch
portrait.
The Fish greeting shows your name, a kaomoji, and the local date and time
with English weekday and month names. Set `MATERIAL_QUIET=1` to skip it.
Run `ff` for the animated mascot and system readout in your wallpaper colors.
Press Enter or Ctrl+C to return to the shell, or run `ff --once` for a single
frame. Piped output uses the matching ASCII drawing.

## Thunar

Thunar uses the included GTK 3 theme and its dedicated sidebar and file-view
styles. The Material icon theme tints folders with the wallpaper’s accent color.
Restart Thunar after switching wallpapers to pick up the palette.

Select the icon theme and hide the menu bar, which moves its entries to a toolbar
button:

```sh
gsettings set org.gnome.desktop.interface icon-theme Material
xfconf-query -c thunar -p /last-menubar-visible -n -t bool -s false
```
