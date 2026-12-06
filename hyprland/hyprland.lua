-- Hyprland Lua config — ported from hyprland.conf (Hyprland 0.57+ reads this file, not the .conf)
-- Wiki: https://wiki.hypr.land/configuring/   Stubs: /usr/share/hypr/stubs/hl.meta.lua


------------------
---- MONITORS ----
------------------

hl.monitor({
    output    = "eDP-1",
    mode      = "preferred",
    position  = "auto",
    scale     = 1.0,
    transform = 0,
})


---------------------
---- MY PROGRAMS ----
---------------------

local terminal       = "kitty"
local fileManager    = "nautilus"
local tuiFileManager = "yazi"
local menu           = "qs ipc call launcher toggle"
local browser        = "brave"
local lock           = "qs ipc call lock activate"


-------------------
---- AUTOSTART ----
-------------------

hl.on("hyprland.start", function()
    hl.exec_cmd("quickshell")
    -- wallpaper: drawn by Quickshell (wallpaper/Background.qml); pick one with SUPER+SHIFT+W
    -- Polkit auth agent — without it GUI apps can never show a password prompt
    hl.exec_cmd("systemctl --user start hyprpolkitagent")
    -- Optional (install first):
    -- hl.exec_cmd("wl-paste --watch cliphist store")
    -- hl.exec_cmd("hypridle")
end)


-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

-- India time for everything Hyprland launches (system clock is UTC until
-- `sudo timedatectl set-timezone Asia/Kolkata` is run)
hl.env("TZ", "Asia/Kolkata")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
-- Icon theme for the Quickshell launcher/notifications (Qt can't find one on its own)
hl.env("QS_ICON_THEME", "Papirus-Dark")
-- Electron apps (brave, discord, …) run native Wayland instead of XWayland
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")


-----------------------
---- LOOK AND FEEL ----
-----------------------

hl.config({
    general = {
        -- Floating-tile look: breathing room between windows and screen edges
        gaps_in  = 5,
        gaps_out = { top = 6, right = 12, bottom = 12, left = 12 },

        border_size = 2,

        -- Yoake border — sunlit cloud gradient that slowly rotates (see borderangle anim)
        col = {
            active_border   = { colors = { "rgba(e2aaa1ff)", "rgba(e9cdb0ff)", "rgba(7a8ca8ff)" }, angle = 45 },
            inactive_border = "rgba(4d4f6355)",
        },

        resize_on_border = true,
        allow_tearing    = false,
        layout           = "dwindle",
    },

    decoration = {
        rounding       = 12,
        rounding_power = 2.5,

        screen_shader = "~/.config/hypr/shaders/vibrance.glsl",

        active_opacity   = 1.0,
        inactive_opacity = 0.92,
        dim_inactive     = true,
        dim_strength     = 0.06,

        shadow = {
            enabled        = true,
            range          = 28,
            render_power   = 3,
            offset         = { 0, 8 },
            color          = 0x66000000,
            color_inactive = 0x33000000,
        },

        blur = {
            enabled           = true,
            size              = 8,
            passes            = 3,
            new_optimizations = true,
            xray              = false,
            noise             = 0.02,
            contrast          = 1.05,
            brightness        = 0.85,
            vibrancy          = 0.2,
            popups            = true,
        },
    },

    animations = {
        enabled = true,
    },

    dwindle = {
        preserve_split = true,
    },

    master = {
        new_status = "master",
    },

    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo   = true,
        animate_manual_resizes  = true,
    },

    input = {
        kb_layout  = "us",
        kb_variant = "",
        kb_model   = "",
        kb_options = "",
        kb_rules   = "",

        follow_mouse = 1,
        sensitivity  = 0,

        touchpad = {
            natural_scroll = true,
        },
    },
})

-- Curves
hl.curve("easeOutQuint",   { type = "bezier", points = { {0.23, 1},    {0.32, 1}    } })
hl.curve("easeInOutCubic", { type = "bezier", points = { {0.65, 0.05}, {0.36, 1}    } })
hl.curve("linear",         { type = "bezier", points = { {0, 0},       {1, 1}       } })
hl.curve("almostLinear",   { type = "bezier", points = { {0.5, 0.5},   {0.75, 1}    } })
hl.curve("quick",          { type = "bezier", points = { {0.15, 0},    {0.1, 1}     } })
hl.curve("overshot",       { type = "bezier", points = { {0.05, 0.9},  {0.1, 1.08}  } })
hl.curve("emphasized",     { type = "bezier", points = { {0.05, 0.7},  {0.1, 1}     } })
hl.curve("menuIn",         { type = "bezier", points = { {0.1, 1},     {0, 1}       } })
hl.curve("menuOut",        { type = "bezier", points = { {0.38, 0.04}, {1, 0.07}    } })

-- Animations — windows pop in with a slight overshoot, workspaces glide + fade,
-- popups (layers) slide down from the bar, the border gradient slowly spins.
hl.animation({ leaf = "global",        enabled = true, speed = 10,   bezier = "default" })
hl.animation({ leaf = "border",        enabled = true, speed = 5,    bezier = "emphasized" })
hl.animation({ leaf = "borderangle",   enabled = true, speed = 60,   bezier = "linear",      style = "loop" })
hl.animation({ leaf = "windows",       enabled = true, speed = 4.5,  bezier = "overshot" })
hl.animation({ leaf = "windowsIn",     enabled = true, speed = 4.5,  bezier = "overshot",    style = "popin 80%" })
hl.animation({ leaf = "windowsOut",    enabled = true, speed = 2.5,  bezier = "menuOut",     style = "popin 85%" })
hl.animation({ leaf = "windowsMove",   enabled = true, speed = 4,    bezier = "emphasized",  style = "slide" })
hl.animation({ leaf = "fadeIn",        enabled = true, speed = 2,    bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",       enabled = true, speed = 1.6,  bezier = "almostLinear" })
hl.animation({ leaf = "fade",          enabled = true, speed = 3,    bezier = "quick" })
hl.animation({ leaf = "fadeDim",       enabled = true, speed = 4,    bezier = "almostLinear" })
hl.animation({ leaf = "layersIn",      enabled = true, speed = 3,    bezier = "menuIn",      style = "slide top" })
hl.animation({ leaf = "layersOut",     enabled = true, speed = 1.6,  bezier = "menuOut",     style = "fade" })
hl.animation({ leaf = "fadeLayersIn",  enabled = true, speed = 2,    bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 1.4,  bezier = "almostLinear" })
hl.animation({ leaf = "workspaces",    enabled = true, speed = 4,    bezier = "emphasized",  style = "slidefade 15%" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 4, bezier = "emphasized",  style = "slidefadevert 20%" })
hl.animation({ leaf = "zoomFactor",    enabled = true, speed = 7,    bezier = "quick" })

hl.gesture({
    fingers   = 3,
    direction = "horizontal",
    action    = "workspace",
})


---------------------
---- KEYBINDINGS ----
---------------------

local mainMod = "SUPER"
local function key(k) return mainMod .. " + " .. k end

hl.bind(key("T"),         hl.dsp.exec_cmd(terminal))
hl.bind(key("W"),         hl.dsp.window.close())
hl.bind(key("M"),         hl.dsp.exit())
hl.bind(key("E"),         hl.dsp.exec_cmd(fileManager))
hl.bind(key("SHIFT + E"), hl.dsp.exec_cmd(terminal .. " -e " .. tuiFileManager))
hl.bind(key("X"),         hl.dsp.window.float({ action = "toggle" }))
hl.bind(key("R"),         hl.dsp.exec_cmd(menu))
hl.bind(key("P"),         hl.dsp.window.pseudo())
hl.bind(key("J"),         hl.dsp.layout("togglesplit"))
hl.bind(key("B"),         hl.dsp.exec_cmd(browser))
hl.bind(key("L"),         hl.dsp.exec_cmd(lock))
hl.bind(key("SHIFT + W"), hl.dsp.exec_cmd("qs ipc call wallpaper toggle")) -- wallpaper picker
hl.bind(key("F"),         hl.dsp.window.fullscreen({ mode = "fullscreen" }))
hl.bind(key("SHIFT + F"), hl.dsp.window.fullscreen({ mode = "maximized" })) -- keeps the bar visible

-- Screenshots (requires grim + slurp)
hl.bind(key("SHIFT + S"), hl.dsp.exec_cmd('grim -g "$(slurp)" - | tee ~/Pictures/Screenshots/$(date +%Y%m%d_%H%M%S).png | wl-copy'))
hl.bind("Print",          hl.dsp.exec_cmd('grim - | tee ~/Pictures/Screenshots/$(date +%Y%m%d_%H%M%S).png | wl-copy'))

-- Focus / move windows with arrows
for _, dir in ipairs({ "left", "right", "up", "down" }) do
    hl.bind(key(dir),          hl.dsp.focus({ direction = dir }))
    hl.bind(key("CTRL + " .. dir), hl.dsp.window.move({ direction = dir }))
end

-- Workspaces 1-10
for i = 1, 10 do
    local k = i % 10
    hl.bind(key(k),              hl.dsp.focus({ workspace = i }))
    hl.bind(key("SHIFT + " .. k), hl.dsp.window.move({ workspace = i }))
end

-- Special workspace (scratchpad) — SUPER+SHIFT+S is reserved for screenshots
hl.bind(key("S"), hl.dsp.workspace.toggle_special("magic"))

-- Scroll through workspaces
hl.bind(key("mouse_down"), hl.dsp.focus({ workspace = "e+1" }))
hl.bind(key("mouse_up"),   hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize with mouse
hl.bind(key("mouse:272"), hl.dsp.window.drag(),   { mouse = true })
hl.bind(key("mouse:273"), hl.dsp.window.resize(), { mouse = true })

-- Multimedia keys (with quickshell OSD)
local media = { locked = true, repeating = true }
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+ && qs ipc call osd volume"), media)
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%- && qs ipc call osd volume"), media)
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle && qs ipc call osd volume"), media)
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), media)
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+ && qs ipc call osd brightness"), media)
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%- && qs ipc call osd brightness"), media)

-- Requires playerctl
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })


--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

-- Ignore maximize requests from apps
hl.window_rule({
    name  = "suppress-maximize",
    match = { class = ".*" },
    suppress_event = "maximize",
})

-- Float the xdg portal file pickers
hl.window_rule({
    name  = "float-file-pickers",
    match = { class = "xdg-desktop-portal-gtk" },
    float = true,
})

-- Spotify — subtle transparency so the blurred wallpaper bleeds through
hl.window_rule({
    name    = "spotify-opacity",
    match   = { class = "Spotify" },
    opacity = "0.60 0.50",
})

-- Blur behind the Quickshell bar / launcher / popups
hl.layer_rule({
    name         = "quickshell-blur",
    match        = { namespace = "quickshell" },
    blur         = true,
    ignore_alpha = 0.3,
})

-- Floating dialogs: centered, sensible size
hl.window_rule({
    name   = "float-dialogs",
    match  = { class = "^(nm-connection-editor|blueman-manager|pavucontrol|org.pulseaudio.pavucontrol|nwg-displays)$" },
    float  = true,
    size   = { 900, 600 },
    center = true,
})

-- Terminals & file managers get a touch of see-through
hl.window_rule({
    name    = "files-opacity",
    match   = { class = "^(org.gnome.Nautilus|thunar)$" },
    opacity = "0.94 0.88",
})

-- Border colours generated from the current wallpaper (quickshell/scripts/wallpaper.py)
pcall(dofile, os.getenv("HOME") .. "/.cache/yoake/hypr-colors.lua")
