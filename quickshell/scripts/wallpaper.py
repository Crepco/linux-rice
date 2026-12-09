#!/usr/bin/env python3
"""Shizuku wallpaper + theme engine.

  wallpaper.py list            JSON list of wallpapers (thumbs + palettes cached)
  wallpaper.py set <path>      switch wallpaper, regenerate colours, recolour apps
  wallpaper.py add <files…>    copy new wallpapers into the folder
  wallpaper.py remove <path>   move one to the bin
  wallpaper.py apply           re-push the current colours to every app
  wallpaper.py mode [dark|light|toggle]   switch light / dark (no arg: print it)

Wallpapers live in ~/Pictures/wallpapers (images, .gif, .mp4/.webm/.mkv/.mov).
Quickshell draws the wallpaper itself (images, gifs and videos) and reads
~/.cache/shizuku/theme.json, which this script writes.
"""
import colorsys
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

HOME = Path.home()
WALL_DIR = HOME / "Pictures" / "wallpapers"
CACHE = HOME / ".cache" / "shizuku"
THUMBS = CACHE / "wall"
INDEX = THUMBS / "index.json"
THEME = CACHE / "theme.json"
KITTY = HOME / ".config" / "kitty" / "shizuku-colors.conf"
HYPR = CACHE / "hypr-colors.lua"
SPICE = HOME / ".config" / "spicetify" / "Themes" / "text" / "color.ini"
STARSHIP = HOME / ".config" / "starship.toml"
FF_SRC = HOME / ".config" / "fastfetch" / "logo.png"          # original artwork (untouched)
FF_OUT = CACHE / "fastfetch-logo.png"                           # recoloured copy fastfetch shows
PALETTES = Path(__file__).resolve().parent.parent / "palettes"   # fixed palettes (e.g. Rosé Pine)
GTK_TEMPLATE = Path(__file__).resolve().parent.parent / "templates" / "gtk.css"
GTK_CSS = [HOME / ".config" / "gtk-3.0" / "gtk.css", HOME / ".config" / "gtk-4.0" / "gtk.css"]
MODE_FILE = CACHE / "mode"


def get_mode() -> str:
    try:
        return "light" if MODE_FILE.read_text().strip() == "light" else "dark"
    except Exception:
        return "dark"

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


# OKLCH: perceptual lightness / chroma / hue, so equal numbers look equally
# bright and vivid whatever the hue (HSL lies about this — yellow vs blue).

def _srgb_to_lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def _lin_to_srgb(c):
    return 12.92 * c if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055


def rgb_to_oklch(r, g, b):
    r, g, b = _srgb_to_lin(r), _srgb_to_lin(g), _srgb_to_lin(b)
    l = (0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b) ** (1 / 3)
    m = (0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b) ** (1 / 3)
    s = (0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b) ** (1 / 3)
    L = 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s
    a = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s
    bb = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
    import math
    return L, math.hypot(a, bb), (math.degrees(math.atan2(bb, a)) % 360)


def _oklch_to_lin(L, C, H):
    import math
    a, b = C * math.cos(math.radians(H)), C * math.sin(math.radians(H))
    l = (L + 0.3963377774 * a + 0.2158037573 * b) ** 3
    m = (L - 0.1055613458 * a - 0.0638541728 * b) ** 3
    s = (L - 0.0894841775 * a - 1.2914855480 * b) ** 3
    return (4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
            -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
            -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s)


def oklch(L, C, H):
    """OKLCH → hex, pulling chroma in until the colour fits in sRGB (keeps hue + lightness)."""
    L = clamp(L, 0, 1)
    lo, hi = 0.0, max(C, 0)
    if all(-1e-4 <= v <= 1 + 1e-4 for v in _oklch_to_lin(L, hi, H)):
        lo = hi
    else:
        for _ in range(24):
            mid = (lo + hi) / 2
            if all(-1e-4 <= v <= 1 + 1e-4 for v in _oklch_to_lin(L, mid, H)):
                lo = mid
            else:
                hi = mid
    return hexc(*(_lin_to_srgb(clamp(v, 0, 1)) for v in _oklch_to_lin(L, lo, H)))


def hdist(a, b):
    """Angular distance between two hues in degrees."""
    d = abs(a - b) % 360
    return min(d, 360 - d)


def hmix(a, b, t):
    """Move hue a toward hue b by fraction t along the short way round."""
    d = ((b - a + 180) % 360) - 180
    return (a + d * t) % 360


@__import__("functools").lru_cache(maxsize=8)
def sample(still: Path):
    """Quantise to a handful of colours → [(weight, L, C, H)] in OKLCH."""
    r = run("magick", str(still), "-resize", "240x240^", "-colors", "16", "-format", "%c", "histogram:info:-")
    cols, total = [], 0
    for line in r.stdout.splitlines():
        m = re.search(r"(\d+):\s*\(\s*([\d.]+),\s*([\d.]+),\s*([\d.]+)", line)
        if not m:
            continue
        n = int(m.group(1))
        cols.append([n, *rgb_to_oklch(*(float(m.group(i)) / 255 for i in (2, 3, 4)))])
        total += n
    for c in cols:
        c[0] /= max(total, 1)
    return cols


def palette(still: Path, mode: str = "dark") -> dict:
    """Colour-theory palette from the wallpaper.

    * base     — the hue of the image's shadows, as a tinted (not grey) dark ramp
    * primary  — the image's most striking colour, pushed to a vivid, readable accent
    * second / third — other real hues from the image, each ≥ 35° away so they
      don't repeat; a one-colour image falls back to its analogous neighbours
      (±40°), so the accents stay in the wallpaper's own colour family
    * red/green/yellow/blue/cyan — kept recognisable but pulled 25% toward the
      primary hue and given its chroma, so they sit in the same family
    * light mode keeps every hue and chroma and flips the lightness ramp: a
      tinted paper background, dark tinted text, deeper accents for contrast
    """
    import math
    cols = sample(still) or [[1.0, 0.6, 0.08, 30.0]]

    # base hue: chroma-weighted circular mean of the darker half of the image
    dark = [c for c in cols if c[1] < 0.55] or cols
    x = sum(c[0] * c[2] * math.cos(math.radians(c[3])) for c in dark)
    y = sum(c[0] * c[2] * math.sin(math.radians(c[3])) for c in dark)
    bh = math.degrees(math.atan2(y, x)) % 360 if (abs(x) + abs(y)) > 1e-5 else 280.0
    dark_c = sum(c[0] * c[2] for c in dark) / max(sum(c[0] for c in dark), 1e-6)
    bc = clamp(dark_c * 0.55, 0.018, 0.045)

    # accents: colourful areas, salience = chroma × presence (ignore near-greys)
    vivid = [c for c in cols if c[2] > 0.025 and c[0] > 0.004]
    sal = lambda c: c[2] ** 1.3 * c[0] ** 0.35 * (1.15 - abs(c[1] - 0.65))
    vivid.sort(key=sal, reverse=True)

    p = vivid[0] if vivid else [0, 0.7, 0.06, hmix(bh, bh + 30, 1)]
    ph, src_c = p[3], p[2]
    # accents get at least this much chroma, more if the image is vivid
    ac = clamp(src_c * 1.15, 0.065, 0.115)   # soft: never neon, whatever the wallpaper

    def pick(avoid, fallback):
        # only clearly coloured areas count: greys with a faint cast turn to mud when boosted
        for c in vivid:
            if c[2] >= 0.05 and c[0] >= 0.01 and all(hdist(c[3], a) >= 35 for a in avoid):
                return c[3], c[2]
        return fallback, None

    # second accent: real image hue if there is one, else analogous (toward the base hue's side)
    side = 1 if ((bh - ph + 360) % 360) < 180 else -1
    sh, s_src = pick([ph], (ph + 40 * side) % 360)
    th, t_src = pick([ph, sh], (ph - 40 * side) % 360)   # else the analogous hue on the other side
    sc = clamp((s_src or src_c) * 1.1, 0.055, 0.10)
    tc = clamp((t_src or src_c) * 1.0, 0.05, 0.09)

    if mode == "light":
        return _light(bh, bc, ph, ac, sh, sc, th, tc)

    # semantic colours: canonical hue nudged toward the primary
    def sem(hue, L=0.76, Cm=1.0):
        return oklch(L, clamp(ac * Cm, 0.07, 0.11), hmix(hue, ph, 0.25))

    c = {
        # tinted dark ramp
        "bg":         oklch(0.205, bc, bh),
        "surfaceAlt": oklch(0.250, bc * 1.05, bh),
        "surface":    oklch(0.300, bc * 1.10, bh),
        "border":     oklch(0.370, bc * 1.00, bh),
        "borderMid":  oklch(0.490, bc * 0.90, bh),
        # text: near-white with a breath of the primary, dim text leans to the base
        "fg":         oklch(0.930, 0.022, ph),
        "fgDim":      oklch(0.780, 0.030, hmix(bh, ph, 0.4)),
        "muted":      oklch(0.620, 0.038, bh),
        # accents
        "peach":      oklch(0.780, ac, ph),
        "peachHi":    oklch(0.870, ac * 0.80, ph),
        "cream":      oklch(0.850, sc, sh),
        "slateBlue":  oklch(0.760, tc, th),
        "mauve":      oklch(0.760, sc * 0.80, hmix(ph, sh, 0.5)),
        "purple":     oklch(0.720, tc * 0.85, hmix(sh, th, 0.5)),
        # semantic
        "rose":       sem(18, 0.70),
        "sage":       sem(150, 0.78),
        "gold":       sem(85, 0.84),
        "teal":       sem(195, 0.78),
    }
    blue = sem(255, 0.72)
    bright = lambda hue, L: sem(hue, L, 0.85)
    c["ansi"] = [c["surface"], c["rose"], c["sage"], c["gold"], blue, c["mauve"], c["teal"], c["fgDim"],
                 c["borderMid"], bright(18, 0.78), bright(150, 0.85), bright(85, 0.90), bright(255, 0.80),
                 oklch(0.84, sc * 0.7, hmix(ph, sh, 0.5)), bright(195, 0.85), c["fg"]]
    return c


def _light(bh, bc, ph, ac, sh, sc, th, tc) -> dict:
    """Same hues as the dark palette on a light ramp. Accents sit around L 0.55–0.62
    so they keep ≥ 4.5:1-ish contrast on the paper background."""
    def sem(hue, L=0.58, Cm=1.0):
        return oklch(L, clamp(ac * Cm, 0.08, 0.12), hmix(hue, ph, 0.25))

    c = {
        # warm-paper ramp, tinted with the shadow hue
        "bg":         oklch(0.965, bc * 0.55, bh),
        "surfaceAlt": oklch(0.935, bc * 0.70, bh),
        "surface":    oklch(0.900, bc * 0.85, bh),
        "border":     oklch(0.840, bc * 0.90, bh),
        "borderMid":  oklch(0.720, bc * 0.90, bh),
        # text: deep and tinted, never pure black
        "fg":         oklch(0.300, 0.035, hmix(bh, ph, 0.3)),
        "fgDim":      oklch(0.450, 0.035, hmix(bh, ph, 0.4)),
        "muted":      oklch(0.580, 0.035, bh),
        # accents
        "peach":      oklch(0.600, ac, ph),
        "peachHi":    oklch(0.530, ac, ph),
        "cream":      oklch(0.560, sc, sh),
        "slateBlue":  oklch(0.580, tc, th),
        "mauve":      oklch(0.580, sc * 0.85, hmix(ph, sh, 0.5)),
        "purple":     oklch(0.540, tc * 0.90, hmix(sh, th, 0.5)),
        # semantic
        "rose":       sem(18, 0.56),
        "sage":       sem(150, 0.58),
        "gold":       sem(85, 0.64),
        "teal":       sem(195, 0.58),
    }
    blue = sem(255, 0.52)
    deep = lambda hue, L: sem(hue, L, 1.05)
    # light terminals: color0 is the light end, color7/15 the dark text end
    c["ansi"] = [c["surface"], c["rose"], c["sage"], c["gold"], blue, c["mauve"], c["teal"], c["fgDim"],
                 c["borderMid"], deep(18, 0.48), deep(150, 0.50), deep(85, 0.56), deep(255, 0.45),
                 oklch(0.50, sc * 0.9, hmix(ph, sh, 0.5)), deep(195, 0.50), c["fg"]]
    return c


# ─────────────────────────────── index ────────────────────────────────

def load_index():
    try:
        return json.loads(INDEX.read_text())
    except Exception:
        return {}


def fixed_palette(p: Path, mode: str):
    """A hand-picked palette for this wallpaper, if palettes/wallpapers.json names one
    (its "colorsLight" in light mode, when it has one)."""
    try:
        name = json.loads((PALETTES / "wallpapers.json").read_text()).get(p.stem)
        if not name:
            return None
        f = json.loads((PALETTES / f"{name}.json").read_text())
        return f.get("colorsLight") if mode == "light" and "colorsLight" in f else f["colors"]
    except Exception as ex:
        print(f"palette override for {p.name}: {ex}", file=sys.stderr)
        return None


def entry(p: Path, index: dict) -> dict:
    """Index entry with "colors" set for the current light/dark mode."""
    mode = get_mode()
    e = _entry(p, index)
    colors = fixed_palette(p, mode) or (e["colorsLight"] if mode == "light" else e["colors"])
    return {**e, "colors": colors, "mode": mode}


PALETTE_VERSION = 4   # bump when palette() changes so cached colours are rebuilt


def _entry(p: Path, index: dict) -> dict:
    key = key_of(p)
    e = index.get(key)
    if e and Path(e["thumb"]).exists() and Path(e["still"]).exists():
        if e.get("pv") != PALETTE_VERSION:
            st = Path(e["still"])
            e["colors"], e["colorsLight"], e["pv"] = palette(st), palette(st, "light"), PALETTE_VERSION
        return e
    still = still_of(p, key)
    e = {
        "path": str(p), "name": p.stem, "kind": kind_of(p), "key": key,
        "still": str(still), "thumb": str(thumb_of(still, key)),
        "colors": palette(still), "colorsLight": palette(still, "light"), "pv": PALETTE_VERSION,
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


def cmd_add(paths):
    """Copy pictures / videos into the wallpaper folder, never overwriting."""
    WALL_DIR.mkdir(parents=True, exist_ok=True)
    added = skipped = 0
    for src in (Path(x).expanduser() for x in paths):
        if not (src.is_file() and kind_of(src)):
            skipped += 1
            continue
        dst, n = WALL_DIR / src.name, 2
        while dst.exists():
            dst, n = WALL_DIR / f"{src.stem}-{n}{src.suffix}", n + 1
        shutil.copy2(src, dst)
        added += 1
    print(json.dumps({"added": added, "skipped": skipped}))


def cmd_remove(path):
    """Move one wallpaper to the bin (recoverable). The current one stays."""
    p = Path(path).resolve()
    if p.parent != WALL_DIR.resolve() or not p.is_file():
        sys.exit(f"not in the wallpaper folder: {p}")
    if THEME.exists() and json.loads(THEME.read_text()).get("wallpaper") == str(p):
        sys.exit("that wallpaper is in use")
    subprocess.run(["gio", "trash", str(p)], check=True)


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
    # extra accents beyond the 16 ANSI colours (used by sylla)
    lines += [f"color16 {c['peach']}", f"color17 {c['cream']}"]
    KITTY.write_text("\n".join(lines) + "\n")
    run("pkill", "-USR1", "-x", "kitty")


def apply_nvim(_c):
    run("pkill", "-USR1", "-x", "nvim")   # colors/shizuku.lua re-reads theme.json


def spice_colors(c):
    """Every --spice-* key the text theme and Spotify itself read; missing keys
    would otherwise fall back to spicetify's green defaults."""
    return {
        "text": c["fg"], "subtext": c["fgDim"], "sidebar-text": c["fg"],
        "main": c["bg"], "main-elevated": c["surfaceAlt"], "main-transition": c["bg"],
        "highlight": c["surface"], "highlight-elevated": c["border"],
        "sidebar": c["bg"], "player": c["bg"], "card": c["surface"], "shadow": "#000000",
        "selected-row": c["fgDim"], "tab-active": c["surface"],
        "button": c["peach"], "button-active": c["peachHi"], "button-secondary": c["fgDim"],
        "button-disabled": c["borderMid"],
        "accent": c["peach"], "accent-active": c["peachHi"], "accent-inactive": c["border"],
        "banner": c["peach"], "header": c["surface"],
        "border-active": c["peach"], "border-inactive": c["border"],
        "notification": c["peach"], "notification-error": c["rose"], "misc": c["muted"],
    }


SPICE_PORT = 9233   # Spotify's local-only debug port (set in ~/.config/spotify-launcher.conf)


def _ws_eval(ws_url, js):
    """Send one Runtime.evaluate over a bare-bones websocket (stdlib only)."""
    import base64, socket, struct
    from urllib.parse import urlparse
    u = urlparse(ws_url)
    s = socket.create_connection((u.hostname, u.port), timeout=2)
    key = base64.b64encode(os.urandom(16)).decode()
    s.sendall((f"GET {u.path} HTTP/1.1\r\nHost: {u.hostname}:{u.port}\r\nUpgrade: websocket\r\n"
               f"Connection: Upgrade\r\nSec-WebSocket-Key: {key}\r\nSec-WebSocket-Version: 13\r\n\r\n").encode())
    if b" 101 " not in s.recv(4096).split(b"\r\n", 1)[0]:
        raise RuntimeError("websocket refused")
    data = json.dumps({"id": 1, "method": "Runtime.evaluate", "params": {"expression": js}}).encode()
    n = len(data)
    head = bytes([0x81]) + (bytes([0x80 | n]) if n < 126 else
                            bytes([0x80 | 126]) + struct.pack(">H", n) if n < 65536 else
                            bytes([0x80 | 127]) + struct.pack(">Q", n))
    mask = os.urandom(4)
    s.sendall(head + mask + bytes(b ^ mask[i % 4] for i, b in enumerate(data)))
    s.recv(4096)   # wait for the reply so the frame isn't dropped on close
    s.close()


def spotify_live(colors):
    """Recolour a running Spotify in place, no restart: overrides the --spice-* vars."""
    import urllib.request
    try:
        with urllib.request.urlopen(f"http://127.0.0.1:{SPICE_PORT}/json", timeout=1) as r:
            pages = [t for t in json.load(r) if t.get("type") == "page" and "xpui" in t.get("url", "")]
    except Exception:
        return   # Spotify not running, or started without the debug port
    css = ":root:root{" + "".join(
        f"--spice-{k}:{v};--spice-rgb-{k}:{','.join(str(int(v[i:i + 2], 16)) for i in (1, 3, 5))};"
        for k, v in colors.items()) + "}"
    js = ("(()=>{let s=document.getElementById('shizuku-live');if(!s){s=document.createElement('style');"
          "s.id='shizuku-live';document.head.appendChild(s)}s.textContent=" + json.dumps(css) + "})()")
    for p in pages:
        _ws_eval(p["webSocketDebuggerUrl"], js)


def apply_spicetify(c):
    if not SPICE.exists():
        return
    colors = {k: v.lower() for k, v in spice_colors(c).items()}
    s = SPICE.read_text()
    block = "\n".join(["[Shizuku]", "; generated by quickshell/scripts/wallpaper.py",
                       *[f"{k:<18} = {strip(v)}" for k, v in colors.items()]])
    s = re.sub(r"\[Shizuku\][^\[]*", block + "\n\n", s, flags=re.S) if "[Shizuku]" in s else s.rstrip() + "\n\n" + block + "\n"
    SPICE.write_text(s)
    spotify_live(colors)   # running Spotify: instantly
    # and bake it in for the next launch (spicetify's binary lives in ~/.spicetify)
    spice = HOME / ".spicetify" / "spicetify"
    if spice.exists():
        subprocess.Popen([str(spice), "refresh", "-q"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                         start_new_session=True)


def apply_fastfetch(c):
    """Gradient-map the fastfetch logo onto the palette: shadows → bg, mids → accents, highlights → cream."""
    if not FF_SRC.exists():
        return
    if get_mode() == "light":   # light: shadows → text colour, highlights → paper
        stops = [c["fg"], c["slateBlue"], c["peach"], c["cream"], c["bg"], "#FFFFFF"]
    else:
        deep = hls(*(lambda h, l, s: (h, l * 0.55, s))(*colorsys.rgb_to_hls(*[int(c["bg"][i:i + 2], 16) / 255 for i in (1, 3, 5)])))
        stops = [deep, c["bg"], c["slateBlue"], c["peach"], c["cream"], "#FFFFFF"]
    clut = THUMBS / "clut.png"
    run("magick", *[f"xc:{s}" for s in stops], "+append", "-filter", "Triangle", "-resize", "256x1!", str(clut))
    tmp = FF_OUT.with_suffix(".tmp.png")
    run("magick", str(FF_SRC), "-colorspace", "gray", "-auto-level", str(clut), "-clut", "-resize", "512x512", str(tmp))
    if tmp.exists():
        tmp.replace(FF_OUT)


def apply_starship(c):
    """Rewrite the [palettes.shizuku] block; starship re-reads its config on every prompt."""
    if not STARSHIP.exists():
        return
    s = STARSHIP.read_text()
    block = "[palettes.shizuku]\n" + "".join(f'{k} = "{v.lower()}"\n' for k, v in {
        "peach": c["peach"], "cream": c["cream"], "rose": c["rose"], "muted": c["muted"]}.items())
    if re.search(r"^\[palettes\.shizuku\]", s, flags=re.M):
        s = re.sub(r"^\[palettes\.shizuku\]\n[^\[]*", block, s, flags=re.M)
    else:
        s = s.rstrip() + "\n\n" + block
    STARSHIP.write_text(s)


def apply_gtk(c):
    """Fill templates/gtk.css with the palette and flip GTK / libadwaita / portals to light or dark."""
    light = get_mode() == "light"
    if GTK_TEMPLATE.exists():
        from string import Template
        css = Template(GTK_TEMPLATE.read_text()).safe_substitute(
            {**{k: v.lower() for k, v in c.items() if isinstance(v, str)},
             "shade": "alpha(black, 0.12)" if light else "alpha(black, 0.36)"})
        for f in GTK_CSS:
            f.parent.mkdir(parents=True, exist_ok=True)
            f.write_text(css)
    # GTK3 reads settings.ini at start; GTK4 / libadwaita / browsers follow the portal setting live
    ini = HOME / ".config" / "gtk-3.0" / "settings.ini"
    if ini.exists():
        t = ini.read_text()
        t = re.sub(r"^gtk-theme-name=.*$", f"gtk-theme-name={'Adwaita' if light else 'Adwaita-dark'}", t, flags=re.M)
        t = re.sub(r"^gtk-application-prefer-dark-theme=.*$", f"gtk-application-prefer-dark-theme={'false' if light else 'true'}", t, flags=re.M)
        t = re.sub(r"^gtk-icon-theme-name=.*$", f"gtk-icon-theme-name={'Papirus' if light else 'Papirus-Dark'}", t, flags=re.M)
        ini.write_text(t)
    gs = ["gsettings", "set", "org.gnome.desktop.interface"]
    run(*gs, "color-scheme", "prefer-light" if light else "prefer-dark")
    run(*gs, "gtk-theme", "Adwaita" if light else "Adwaita-dark")
    run(*gs, "icon-theme", "Papirus" if light else "Papirus-Dark")


def apply_sddm(c):
    """Login screen colours and picture. sddm/install.sh makes just these two
    files ours, so no root is needed; skipped if the theme isn't installed."""
    theme = Path("/usr/share/sddm/themes/shizuku")
    conf, picture = theme / "theme.conf.user", theme / "background.jpg"
    if not (os.access(conf, os.W_OK) and os.access(picture, os.W_OK)):
        return
    keys = ("bg", "surface", "fg", "muted", "peach", "cream", "rose")
    conf.write_text("[General]\n" + "".join(f'{k}="{c[k]}"\n' for k in keys))
    still = json.loads(THEME.read_text())["still"]
    run("magick", still, "-resize", "1920x1080^", "-gravity", "center", "-extent", "1920x1080",
        "-quality", "90", f"jpg:{picture}")


# ───────────────────────────── cursor ─────────────────────────────────
# Adwaita's cursors repainted from the palette: the black body takes the text
# colour, the white outline the background, so dark mode gets a cream cursor
# and light mode a deep one, tinted by every wallpaper. Written straight as
# XCursor files (no extra tools). Two theme names alternate so Hyprland
# actually reloads; ~/.cache/shizuku/cursor remembers the live one for login.
CURSOR_SRC = Path("/usr/share/icons/Adwaita/cursors")
CURSOR_SIZES = (24, 30, 36, 48)
CURSOR_FILE = CACHE / "cursor"


def _xcursor_images(data):
    import struct
    _, _, n = struct.unpack_from("<III", data, 4)
    for i in range(n):
        typ, size, pos = struct.unpack_from("<III", data, 16 + i * 12)
        if typ != 0xFFFD0002 or size not in CURSOR_SIZES:
            continue
        _, _, _, _, w, h, xh, yh, delay = struct.unpack_from("<9I", data, pos)
        yield size, w, h, xh, yh, delay, data[pos + 36: pos + 36 + w * h * 4]


def _xcursor_write(path, images):
    import struct
    n = len(images)
    out = [struct.pack("<4sIII", b"Xcur", 16, 0x10000, n)]
    pos = 16 + n * 12
    for size, w, h, *_ in images:
        out.append(struct.pack("<III", 0xFFFD0002, size, pos))
        pos += 36 + w * h * 4
    for size, w, h, xh, yh, delay, px in images:
        out.append(struct.pack("<9I", 36, 0xFFFD0002, size, 1, w, h, xh, yh, delay))
        out.append(px)
    path.write_bytes(b"".join(out))


def apply_cursor(c):
    import array
    if not CURSOR_SRC.is_dir():
        return
    rgb = lambda hx: tuple(int(hx[i:i + 2], 16) for i in (1, 3, 5))
    body, edge = rgb(c["fg"]), rgb(c["bg"])
    cache = {}

    def paint(p):              # premultiplied ARGB in, premultiplied ARGB out
        a = p >> 24
        if a == 0:
            return p
        r, g, b = (p >> 16 & 255) * 255 // a, (p >> 8 & 255) * 255 // a, (p & 255) * 255 // a
        light = (r + g + b) / 765
        if a < 200 and light < 0.5:      # the soft drop shadow stays a shadow
            return p
        nr, ng, nb = (round((body[k] * (1 - light) + edge[k] * light) * a / 255) for k in range(3))
        return a << 24 | nr << 16 | ng << 8 | nb

    old = CURSOR_FILE.read_text().strip() if CURSOR_FILE.exists() else ""
    name = "Shizuku-b" if old == "Shizuku-a" else "Shizuku-a"
    root = HOME / ".local" / "share" / "icons" / name
    out = root / "cursors"
    out.mkdir(parents=True, exist_ok=True)
    (root / "index.theme").write_text(f"[Icon Theme]\nName={name}\nComment=Adwaita repainted from the Shizuku palette\nInherits=Adwaita\n")
    for f in CURSOR_SRC.iterdir():
        dst = out / f.name
        if f.is_symlink():
            if dst.is_symlink() or dst.exists():
                dst.unlink()
            dst.symlink_to(os.readlink(f))
            continue
        imgs = []
        for size, w, h, xh, yh, delay, px in _xcursor_images(f.read_bytes()):
            a = array.array("I", px)
            for i, p in enumerate(a):
                q = cache.get(p)
                if q is None:
                    q = cache[p] = paint(p)
                a[i] = q
            imgs.append((size, w, h, xh, yh, delay, a.tobytes()))
        if dst.is_symlink():
            dst.unlink()
        _xcursor_write(dst, imgs)
    CURSOR_FILE.write_text(name + "\n")
    run("hyprctl", "setcursor", name, "24")
    run("gsettings", "set", "org.gnome.desktop.interface", "cursor-theme", name)


def apply_all(c):
    for f in (apply_hypr, apply_kitty, apply_nvim, apply_cursor, apply_spicetify, apply_fastfetch, apply_starship, apply_gtk, apply_sddm):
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
    theme = {"wallpaper": e["path"], "kind": e["kind"], "still": e["still"], "mode": e["mode"], "colors": e["colors"]}
    tmp = THEME.with_suffix(".tmp")
    tmp.write_text(json.dumps(theme, indent=2))
    tmp.replace(THEME)          # atomic: Quickshell's file watcher never sees half a file
    apply_all(e["colors"])
    print(json.dumps(theme))


def cmd_mode(arg):
    cur = get_mode()
    if arg is None:
        print(cur)
        return
    new = {"toggle": "light" if cur == "dark" else "dark"}.get(arg, arg)
    if new not in ("dark", "light"):
        sys.exit("mode must be dark, light or toggle")
    CACHE.mkdir(parents=True, exist_ok=True)
    MODE_FILE.write_text(new + "\n")
    try:
        wall = json.loads(THEME.read_text())["wallpaper"]
    except Exception:
        wall = str(WALL_DIR / "wallpaper.png")
    cmd_set(wall)


def cmd_apply():
    apply_all(json.loads(THEME.read_text())["colors"])


if __name__ == "__main__":
    a = sys.argv[1:]
    if a[:1] == ["list"]:
        cmd_list()
    elif a[:1] == ["set"] and len(a) == 2:
        cmd_set(a[1])
    elif a[:1] == ["mode"] and len(a) <= 2:
        cmd_mode(a[1] if len(a) == 2 else None)
    elif a[:1] == ["add"] and len(a) > 1:
        cmd_add(a[1:])
    elif a[:1] == ["remove"] and len(a) == 2:
        cmd_remove(a[1])
    elif a[:1] == ["apply"]:
        cmd_apply()
    else:
        sys.exit(__doc__)
