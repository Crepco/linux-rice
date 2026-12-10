# fastfetch

[fastfetch](https://github.com/fastfetch-cli/fastfetch) system info, Shizuku style: the rice's name as a pixel wordmark on top, then the specs with their labels in a rounded box and the palette as dots at the bottom.

## Files

| File | Purpose |
| --- | --- |
| [config.jsonc](config.jsonc) | Layout, modules, box and colours |
| [wordmark.txt](wordmark.txt) | The "SHIZUKU" wordmark, drawn in half-block characters |

## Colours

Nothing is generated per wallpaper. The config uses kitty's palette slots, which
`quickshell/scripts/wallpaper.py` rewrites on every wallpaper or light/dark change:

- wordmark and labels: `color16` (the palette accent)
- box: `color8`
- tagline: `color7`

So the next `fastfetch` you run already matches the wallpaper.

## Install

```bash
sudo pacman -S fastfetch
```

Needs a Nerd Font in the terminal for the label icons (the rice uses JetBrainsMono Nerd Font).
