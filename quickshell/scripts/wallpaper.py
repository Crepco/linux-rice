#!/usr/bin/env python3
"""Yoake wallpaper + theme engine.

  wallpaper.py list            JSON list of wallpapers (thumbs + palettes cached)
  wallpaper.py set <path>      switch wallpaper, regenerate colours, recolour apps
  wallpaper.py apply           re-push the current colours to every app

Wallpapers live in ~/Pictures/wallpapers (images, .gif, .mp4/.webm/.mkv/.mov).
Quickshell draws the wallpaper itself (images, gifs and videos) and reads
~/.cache/yoake/theme.json, which this script writes.
"""
import colorsys
import hashlib
import json
import os
import re
import subprocess
import sys
from pathlib import Path

HOME = Path.home()
WALL_DIR = HOME / "Pictures" / "wallpapers"
CACHE = HOME / ".cache" / "yoake"
THUMBS = CACHE / "wall"
INDEX = THUMBS / "index.json"
THEME = CACHE / "theme.json"
KITTY = HOME / ".config" / "kitty" / "yoake-colors.conf"
HYPR = CACHE / "hypr-colors.lua"
SPICE = HOME / ".config" / "spicetify" / "Themes" / "text" / "color.ini"
STARSHIP = HOME / ".config" / "starship.toml"
FF_SRC = HOME / ".config" / "fastfetch" / "logo.png"          # original artwork (untouched)
FF_OUT = CACHE / "fastfetch-logo.png"                           # recoloured copy fastfetch shows
PALETTES = Path(__file__).resolve().parent.parent / "palettes"   # fixed palettes (e.g. Rosé Pine)

IMAGE = {".png", ".jpg", ".jpeg", ".webp", ".bmp"}
ANIM = {".gif"}
VIDEO = {".mp4", ".webm", ".mkv", ".mov"}


def kind_of(p: Path) -> str:
    e = p.suffix.lower()
    return "image" if e in IMAGE else "gif" if e in ANIM else "video" if e in VIDEO else ""


def run(*cmd, **kw):
    return subprocess.run(cmd, capture_output=True, text=True, **kw)


# ───────────────────────── stills + thumbnails ─────────────────────────

def key_of(p: Path) -> str:
    st = p.stat()
    return hashlib.sha1(f"{p}:{st.st_mtime_ns}:{st.st_size}".encode()).hexdigest()[:16]


def still_of(p: Path, key: str) -> Path:
    """A full-size still frame (for videos/gifs) used by the lock screen and palette."""
    k = kind_of(p)
    if k == "image":
        return p
    out = THUMBS / f"{key}-still.jpg"
    if not out.exists():
        if k == "video":
            run("ffmpeg", "-v", "error", "-y", "-ss", "1", "-i", str(p), "-frames:v", "1", "-q:v", "2", str(out))
            if not out.exists():  # very short clip
                run("ffmpeg", "-v", "error", "-y", "-i", str(p), "-frames:v", "1", "-q:v", "2", str(out))
        else:
            run("magick", f"{p}[0]", "-quality", "92", str(out))
    return out


def thumb_of(still: Path, key: str) -> Path:
    out = THUMBS / f"{key}-thumb.jpg"
    if not out.exists():
        run("magick", str(still), "-resize", "512x288^", "-gravity", "center", "-extent", "512x288",
            "-quality", "88", str(out))
    return out


# ─────────────────────────────── palette ───────────────────────────────

def hexc(r, g, b):
    return "#%02X%02X%02X" % tuple(max(0, min(255, round(v * 255))) for v in (r, g, b))


def hls(h, l, s):
    return hexc(*colorsys.hls_to_rgb(h % 1.0, max(0, min(1, l)), max(0, min(1, s))))


def hue_dist(a, b):
    d = abs(a - b) % 1.0
    return min(d, 1 - d)


def clamp(v, lo, hi):
    return max(lo, min(hi, v))


def sample(still: Path):
    """Quantise to a handful of colours → [(weight, h, l, s)]."""
    r = run("magick", str(still), "-resize", "200x200^", "-colors", "12", "-format", "%c", "histogram:info:-")
    cols, total = [], 0
    for line in r.stdout.splitlines():
        m = re.search(r"(\d+):\s*\(\s*([\d.]+),\s*([\d.]+),\s*([\d.]+)", line)
        if not m:
            continue
        n = int(m.group(1))
        rgb = [float(m.group(i)) / 255 for i in (2, 3, 4)]
        h, l, s = colorsys.rgb_to_hls(*rgb)
        cols.append([n, h, l, s])
        total += n
    for c in cols:
        c[0] /= max(total, 1)
    return cols


def palette(still: Path) -> dict:
    cols = sample(still)
    if not cols:
        cols = [[1.0, 0.66, 0.4, 0.2]]

    # primary accent: vivid, mid-to-light, and reasonably present
    def score(c):
        w, h, l, s = c
        light = 1 - abs(l - 0.62) * 1.6
        return s * max(light, 0.05) * (w ** 0.35)

    accent = max(cols, key=score)
    ah, al, as_ = accent[1], accent[2], accent[3]
    if as_ < 0.08:          # monochrome wallpaper: borrow a warm default
        ah, as_ = 0.03, 0.4

    # secondary: a different hue, prefer bright
    others = [c for c in cols if hue_dist(c[1], ah) > 0.06 and c[3] > 0.1]
    if others:
        sec = max(others, key=lambda c: c[3] * (0.3 + c[2]) * (c[0] ** 0.3))
        sh, ss = sec[1], sec[3]
    else:
        sh, ss = ah + 0.07, as_

    # tertiary: the hue furthest from the accent (cool counterpoint)
    far = [c for c in cols if c[3] > 0.12 and c[0] >= 0.04 and hue_dist(c[1], ah) >= 0.12]
    th = max(far, key=lambda c: c[0] * c[3])[1] if far else ah + 0.12   # else: analogous shift

    # base: the hue of the dark areas (circular weighted mean)
    import math
    dark = [c for c in cols if c[2] < 0.45] or cols
    x = sum(c[0] * math.cos(2 * math.pi * c[1]) for c in dark)
    y = sum(c[0] * math.sin(2 * math.pi * c[1]) for c in dark)
    bh = (math.atan2(y, x) / (2 * math.pi)) % 1.0 if (x or y) else ah
    bs = clamp(sum(c[0] * c[3] for c in dark) / max(sum(c[0] for c in dark), 1e-6), 0.1, 0.24)

    a_s = clamp(as_, 0.38, 0.62)
    s_s = clamp(ss, 0.3, 0.55)
    return {
        "bg":        hls(bh, 0.150, bs),
        "surface":   hls(bh, 0.250, bs * 0.8),
        "surfaceAlt": hls(bh, 0.195, bs * 0.85),
        "border":    hls(bh, 0.350, bs * 0.6),
        "borderMid": hls(bh, 0.480, bs * 0.45),
        "fg":        hls(sh, 0.840, s_s * 0.9),
        "fgDim":     hls(sh, 0.760, 0.16),
        "muted":     hls(bh + 0.05, 0.580, 0.10),
        "peach":     hls(ah, 0.760, a_s),
        "peachHi":   hls(ah + 0.015, 0.810, a_s),
        "cream":     hls(sh, 0.840, s_s * 0.9),
        "mauve":     hls(bh + 0.05, 0.600, 0.14),
        "purple":    hls(bh + 0.05, 0.600, 0.14),
        "slateBlue": hls(th, 0.620, clamp(as_ * 0.6, 0.22, 0.38)),
        "sage":      hls(0.41, 0.620, 0.16),
        "teal":      hls(0.50, 0.580, 0.13),
        "rose":      hls(0.0, 0.630, 0.36),
        "gold":      hls(0.105, 0.700, 0.45),
    }


# ─────────────────────────────── index ────────────────────────────────

def load_index():
    try:
        return json.loads(INDEX.read_text())
    except Exception:
        return {}


def fixed_palette(p: Path):
    """A hand-picked palette for this wallpaper, if palettes/wallpapers.json names one."""
    try:
        name = json.loads((PALETTES / "wallpapers.json").read_text()).get(p.stem)
        return json.loads((PALETTES / f"{name}.json").read_text())["colors"] if name else None
    except Exception as ex:
        print(f"palette override for {p.name}: {ex}", file=sys.stderr)
        return None


def entry(p: Path, index: dict) -> dict:
    e = _entry(p, index)
    fixed = fixed_palette(p)
    return {**e, "colors": fixed} if fixed else e


def _entry(p: Path, index: dict) -> dict:
    key = key_of(p)
    if key in index and Path(index[key]["thumb"]).exists() and Path(index[key]["still"]).exists():
        return index[key]
    still = still_of(p, key)
    e = {
        "path": str(p), "name": p.stem, "kind": kind_of(p), "key": key,
        "still": str(still), "thumb": str(thumb_of(still, key)),
        "colors": palette(still),
    }
    index[key] = e
    return e


def cmd_list():
    THUMBS.mkdir(parents=True, exist_ok=True)
    index = load_index()
    files = sorted((p for p in WALL_DIR.iterdir() if p.is_file() and kind_of(p)), key=lambda p: p.name.lower())
    out = [entry(p, index) for p in files]
    live = {e["key"] for e in out}
    index = {k: v for k, v in index.items() if k in live}
    INDEX.write_text(json.dumps(index))
    print(json.dumps(out))


# ───────────────────────────── appliers ───────────────────────────────

def strip(c):
    return c.lstrip("#").lower()


def apply_hypr(c):
    active = f'{{ colors = {{ "rgba({strip(c["peach"])}ff)", "rgba({strip(c["cream"])}ff)", "rgba({strip(c["slateBlue"])}ff)" }}, angle = 45 }}'
    inactive = f'"rgba({strip(c["border"])}55)"'
    lua = f"hl.config({{ general = {{ col = {{ active_border = {active}, inactive_border = {inactive} }} }} }})"
    HYPR.write_text("-- generated by quickshell/scripts/wallpaper.py\n" + lua + "\n")
    run("hyprctl", "eval", lua)


def apply_kitty(c):
    ansi = c.get("ansi") or [
            c["surface"], c["rose"], c["sage"], c["gold"], c["slateBlue"], c["mauve"], c["teal"], c["fgDim"],
            c["borderMid"], c["peach"], hls(0.41, 0.72, 0.22), c["cream"], hls(0.6, 0.75, 0.3), c["peachHi"],
            hls(0.5, 0.7, 0.2), c["fg"]]
    lines = [
        "# generated by quickshell/scripts/wallpaper.py — changes with the wallpaper",
        f"foreground {c['fg']}", f"background {c['bg']}",
        f"selection_foreground {c['bg']}", f"selection_background {c['peach']}",
        f"cursor {c['peach']}", f"cursor_text_color {c['bg']}", f"url_color {c['cream']}",
        f"active_border_color {c['peach']}", f"inactive_border_color {c['border']}",
        f"active_tab_foreground {c['bg']}", f"active_tab_background {c['peach']}",
        f"inactive_tab_foreground {c['fgDim']}", f"inactive_tab_background {c['surface']}",
        f"tab_bar_background {c['bg']}",
    ] + [f"color{i} {v}" for i, v in enumerate(ansi)]
    KITTY.write_text("\n".join(lines) + "\n")
    run("pkill", "-USR1", "-x", "kitty")


def apply_nvim(_c):
    run("pkill", "-USR1", "-x", "nvim")   # colors/yoake.lua re-reads theme.json


def apply_spicetify(c):
    if not SPICE.exists():
        return
    s = SPICE.read_text()
    block = "\n".join([
        "[Yoake]",
        "; generated by quickshell/scripts/wallpaper.py",
        *[f"{k:<18} = {strip(v)}" for k, v in {
            "accent": c["peach"], "accent-active": c["peachHi"], "accent-inactive": c["border"],
            "banner": c["peach"], "border-active": c["peach"], "border-inactive": c["border"],
            "header": c["surface"], "highlight": c["surface"], "main": c["bg"],
            "notification": c["peach"], "notification-error": c["rose"],
            "subtext": c["fgDim"], "text": c["fg"],
        }.items()],
    ])
    s = re.sub(r"\[Yoake\][^\[]*", block + "\n\n", s, flags=re.S) if "[Yoake]" in s else s.rstrip() + "\n\n" + block + "\n"
    SPICE.write_text(s)
    # spicetify's binary lives in ~/.spicetify; refresh in the background (Spotify picks it up on restart)
    spice = HOME / ".spicetify" / "spicetify"
    if spice.exists():
        subprocess.Popen([str(spice), "refresh", "-q"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                         start_new_session=True)


def apply_fastfetch(c):
    """Gradient-map the fastfetch logo onto the palette: shadows → bg, mids → accents, highlights → cream."""
    if not FF_SRC.exists():
        return
    deep = hls(*(lambda h, l, s: (h, l * 0.55, s))(*colorsys.rgb_to_hls(*[int(c["bg"][i:i + 2], 16) / 255 for i in (1, 3, 5)])))
    stops = [deep, c["bg"], c["slateBlue"], c["peach"], c["cream"], "#FFFFFF"]
    clut = THUMBS / "clut.png"
    run("magick", *[f"xc:{s}" for s in stops], "+append", "-filter", "Triangle", "-resize", "256x1!", str(clut))
    tmp = FF_OUT.with_suffix(".tmp.png")
    run("magick", str(FF_SRC), "-colorspace", "gray", "-auto-level", str(clut), "-clut", "-resize", "512x512", str(tmp))
    if tmp.exists():
        tmp.replace(FF_OUT)


def apply_starship(c):
    """Rewrite the [palettes.yoake] block; starship re-reads its config on every prompt."""
    if not STARSHIP.exists():
        return
    s = STARSHIP.read_text()
    block = "[palettes.yoake]\n" + "".join(f'{k} = "{v.lower()}"\n' for k, v in {
        "peach": c["peach"], "cream": c["cream"], "rose": c["rose"], "muted": c["muted"]}.items())
    if re.search(r"^\[palettes\.yoake\]", s, flags=re.M):
        s = re.sub(r"^\[palettes\.yoake\]\n[^\[]*", block, s, flags=re.M)
    else:
        s = s.rstrip() + "\n\n" + block
    STARSHIP.write_text(s)


def apply_all(c):
    for f in (apply_hypr, apply_kitty, apply_nvim, apply_spicetify, apply_fastfetch, apply_starship):
        try:
            f(c)
        except Exception as ex:  # one app failing shouldn't stop the rest
            print(f"{f.__name__}: {ex}", file=sys.stderr)


def cmd_set(path):
    THUMBS.mkdir(parents=True, exist_ok=True)
    p = Path(path).expanduser().resolve()
    if not p.exists() or not kind_of(p):
        sys.exit(f"not a wallpaper: {p}")
    index = load_index()
    e = entry(p, index)
    INDEX.write_text(json.dumps(index))
    theme = {"wallpaper": e["path"], "kind": e["kind"], "still": e["still"], "colors": e["colors"]}
    tmp = THEME.with_suffix(".tmp")
    tmp.write_text(json.dumps(theme, indent=2))
    tmp.replace(THEME)          # atomic: Quickshell's file watcher never sees half a file
    apply_all(e["colors"])
    print(json.dumps(theme))


def cmd_apply():
    apply_all(json.loads(THEME.read_text())["colors"])


if __name__ == "__main__":
    a = sys.argv[1:]
    if a[:1] == ["list"]:
        cmd_list()
    elif a[:1] == ["set"] and len(a) == 2:
        cmd_set(a[1])
    elif a[:1] == ["apply"]:
        cmd_apply()
    else:
        sys.exit(__doc__)
