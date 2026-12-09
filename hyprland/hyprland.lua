-- Hyprland Lua config — ported from hyprland.conf (Hyprland 0.57+ reads this file, not the .conf)
-- Wiki: https://wiki.hypr.land/configuring/   Stubs: /usr/share/hypr/stubs/hl.meta.lua

------------------
---- MONITORS ----
------------------

hl.monitor({
	output = "eDP-1",
	mode = "preferred",
	position = "auto",
	scale = 1.0,
	transform = 0,
})

---------------------
---- PREFERENCES ----
---------------------

-- Choices made in the Settings window (quickshell/Prefs.qml writes prefs.lua).
-- Anything not chosen there keeps the value written in this file.
local ok, prefs = pcall(dofile, os.getenv("HOME") .. "/.config/hypr/prefs.lua")
if not ok or type(prefs) ~= "table" then
	prefs = {}
end
local function pref(section, name, default)
	local t = prefs[section]
	if t and t[name] ~= nil then
		return t[name]
	end
	return default
end

---------------------
---- MY PROGRAMS ----
---------------------

local terminal = pref("apps", "terminal", "kitty")
local fileManager = pref("apps", "files", "nautilus")
local tuiFileManager = "yazi"
local menu = "qs ipc call launcher toggle"
local browser = pref("apps", "browser", "brave")
local lock = "qs ipc call lock activate"

-------------------
---- AUTOSTART ----
-------------------

hl.on("hyprland.start", function()
	-- Wake and unlock the secret store (KWallet / gnome-keyring) before anything
	-- else. Brave, Claude, VS Code and other Chromium/Electron apps keep the key
	-- for their login cookies there; an app that starts before the store is up
	-- falls back to a throwaway key and drops every saved login.
	hl.exec_cmd("secret-tool search --unlock xdg:schema chrome_libsecret_os_crypt_password_v2")
	-- Quickshell on the AMD iGPU (the one driving the screen) instead of the
	-- NVIDIA dGPU: Mesa EGL + VA-API video decode. MALLOC_ARENA_MAX trims
	-- glibc's per-thread heaps, which bloat Qt's many threads.
	hl.exec_cmd("env __EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/50_mesa.json LIBVA_DRIVER_NAME=radeonsi QT_FFMPEG_DECODING_HW_DEVICE_TYPES=vaapi MALLOC_ARENA_MAX=2 quickshell")
	-- wallpaper: drawn by Quickshell (wallpaper/Background.qml); pick one with SUPER+SHIFT+W
	-- Polkit auth agent: Quickshell draws the admin password prompt (polkit/PolkitDialog.qml)
	-- and falls back to starting hyprpolkitagent itself if it can't register
	-- clipboard history (Super+V)
	if pref("services", "clipboard", true) then
		hl.exec_cmd("wl-paste --type text --watch cliphist -max-items 200 store")
		hl.exec_cmd("wl-paste --type image --watch cliphist -max-items 200 store")
	end
	-- dim / lock / sleep when idle (hypridle.conf)
	if pref("services", "idle", true) then
		hl.exec_cmd("hypridle")
	end
	-- your own startup apps (desktop entry ids)
	for _, id in ipairs(prefs.startup or {}) do
		hl.exec_cmd("uwsm app -- '" .. id:gsub("'", "") .. "'")
	end
end)

-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

-- India time for everything Hyprland launches (system clock is UTC until
-- `sudo timedatectl set-timezone Asia/Kolkata` is run)
hl.env("TZ", "Asia/Kolkata")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
-- cursor painted from the wallpaper palette (quickshell/scripts/wallpaper.py);
-- the file names whichever of Shizuku-a / Shizuku-b is current
do
	local f = io.open(os.getenv("HOME") .. "/.cache/shizuku/cursor")
	local name = f and f:read("l") or "Adwaita"
	if f then f:close() end
	hl.env("XCURSOR_THEME", name)
	hl.env("HYPRCURSOR_THEME", name)
	hl.exec_cmd("hyprctl setcursor " .. name .. " 24")
end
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
		gaps_in = 5,
		gaps_out = { top = 6, right = 12, bottom = 12, left = 12 },

		border_size = 2,

		-- Shizuku border — sunlit cloud gradient that slowly rotates (see borderangle anim)
		col = {
			active_border = { colors = { "rgba(e2aaa1ff)", "rgba(e9cdb0ff)", "rgba(7a8ca8ff)" }, angle = 45 },
			inactive_border = "rgba(4d4f6355)",
		},

		resize_on_border = true,
		allow_tearing = false,
		layout = "dwindle",
	},

	decoration = {
		rounding = 12,
		rounding_power = 2.5,

		screen_shader = "~/.config/hypr/shaders/vibrance.glsl",

		active_opacity = 1.0,
		inactive_opacity = 0.92,
		dim_inactive = true,
		dim_strength = 0.06,

		shadow = {
			enabled = true,
			range = 28,
			render_power = 3,
			offset = { 0, 8 },
			color = 0x66000000,
			color_inactive = 0x33000000,
		},

		blur = {
			enabled = true,
			size = 8,
			passes = 3,
			new_optimizations = true,
			xray = false,
			noise = 0.02,
			contrast = 1.05,
			brightness = 0.85,
			vibrancy = 0.2,
			popups = true,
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
		disable_hyprland_logo = true,
		animate_manual_resizes = true,
	},

	input = {
		kb_layout = "us",
		kb_variant = "",
		kb_model = "",
		kb_options = "",
		kb_rules = "",

		follow_mouse = 1,
		sensitivity = 0,

		touchpad = {
			natural_scroll = true,
		},
	},
})

-- Curves
hl.curve("easeOutQuint", { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })
hl.curve("easeInOutCubic", { type = "bezier", points = { { 0.65, 0.05 }, { 0.36, 1 } } })
hl.curve("linear", { type = "bezier", points = { { 0, 0 }, { 1, 1 } } })
hl.curve("almostLinear", { type = "bezier", points = { { 0.5, 0.5 }, { 0.75, 1 } } })
hl.curve("quick", { type = "bezier", points = { { 0.15, 0 }, { 0.1, 1 } } })
hl.curve("overshot", { type = "bezier", points = { { 0.05, 0.9 }, { 0.1, 1.08 } } })
hl.curve("emphasized", { type = "bezier", points = { { 0.05, 0.7 }, { 0.1, 1 } } })
hl.curve("menuIn", { type = "bezier", points = { { 0.1, 1 }, { 0, 1 } } })
hl.curve("menuOut", { type = "bezier", points = { { 0.38, 0.04 }, { 1, 0.07 } } })

local function animation(a)
	if a.leaf ~= "borderangle" then
		a.speed = a.speed * pref("look", "animSpeed", 1) -- smaller is quicker
	end
	hl.animation(a)
end

-- Animations — windows pop in with a slight overshoot, workspaces glide + fade,
-- popups (layers) slide down from the bar, the border gradient slowly spins.
animation({ leaf = "global", enabled = true, speed = 10, bezier = "default" })
animation({ leaf = "border", enabled = true, speed = 5, bezier = "emphasized" })
animation({ leaf = "borderangle", enabled = true, speed = 60, bezier = "linear", style = "loop" })
animation({ leaf = "windows", enabled = true, speed = 4.5, bezier = "overshot" })
animation({ leaf = "windowsIn", enabled = true, speed = 4.5, bezier = "overshot", style = "popin 80%" })
animation({ leaf = "windowsOut", enabled = true, speed = 2.5, bezier = "menuOut", style = "popin 85%" })
animation({ leaf = "windowsMove", enabled = true, speed = 4, bezier = "emphasized", style = "slide" })
animation({ leaf = "fadeIn", enabled = true, speed = 2, bezier = "almostLinear" })
animation({ leaf = "fadeOut", enabled = true, speed = 1.6, bezier = "almostLinear" })
animation({ leaf = "fade", enabled = true, speed = 3, bezier = "quick" })
animation({ leaf = "fadeDim", enabled = true, speed = 4, bezier = "almostLinear" })
animation({ leaf = "layersIn", enabled = true, speed = 3, bezier = "menuIn", style = "slide top" })
animation({ leaf = "layersOut", enabled = true, speed = 1.6, bezier = "menuOut", style = "fade" })
animation({ leaf = "fadeLayersIn", enabled = true, speed = 2, bezier = "almostLinear" })
animation({ leaf = "fadeLayersOut", enabled = true, speed = 1.4, bezier = "almostLinear" })
animation({ leaf = "workspaces", enabled = true, speed = 4, bezier = "emphasized", style = "slidefade 15%" })
animation({
	leaf = "specialWorkspace",
	enabled = true,
	speed = 4,
	bezier = "emphasized",
	style = "slidefadevert 20%",
})
animation({ leaf = "zoomFactor", enabled = true, speed = 7, bezier = "quick" })

hl.gesture({
	fingers = 3,
	direction = "horizontal",
	action = "workspace",
})

---------------------
---- KEYBINDINGS ----
---------------------

local mainMod = "SUPER"
local function key(k)
	return mainMod .. " + " .. k
end

-- Every shortcut has a "Group: what it does" description: the Settings window
-- (Super+I) lists them straight from `hyprctl binds`.
local function bind(keys, dispatcher, description, opts)
	local o = { description = description }
	for k, v in pairs(opts or {}) do
		o[k] = v
	end
	-- a shortcut changed in Settings replaces the one written here
	hl.bind((prefs.keys or {})[description] or keys, dispatcher, o)
end

-- while Settings is recording a new shortcut, nothing else may fire
hl.define_submap("capture", function()
	hl.bind("SUPER + Escape", hl.dsp.submap("reset"))
end)

bind(key("T"), hl.dsp.exec_cmd(terminal), "Apps: Terminal")
bind(key("B"), hl.dsp.exec_cmd(browser), "Apps: Browser")
bind(key("E"), hl.dsp.exec_cmd(fileManager), "Apps: Files")
bind(key("SHIFT + E"), hl.dsp.exec_cmd(terminal .. " -e " .. tuiFileManager), "Apps: Files in the terminal")

bind(key("R"), hl.dsp.exec_cmd(menu), "Shell: App launcher")
bind(key("I"), hl.dsp.exec_cmd("qs ipc call settings toggle"), "Shell: Settings")
bind(key("SHIFT + W"), hl.dsp.exec_cmd("qs ipc call wallpaper toggle"), "Shell: Wallpaper picker")
bind(key("V"), hl.dsp.exec_cmd("qs ipc call clipboard toggle"), "Shell: Clipboard history")
bind(key("N"), hl.dsp.exec_cmd("qs ipc call notes toggle"), "Shell: Quick notes")
bind(key("Tab"), hl.dsp.exec_cmd("qs ipc call overview toggle"), "Shell: Workspace overview")
bind(key("L"), hl.dsp.exec_cmd(lock), "Shell: Lock screen")

bind(key("W"), hl.dsp.window.close(), "Windows: Close")
bind(key("X"), hl.dsp.window.float({ action = "toggle" }), "Windows: Float or tile")
bind(key("F"), hl.dsp.window.fullscreen({ mode = "fullscreen" }), "Windows: Fullscreen")
bind(key("SHIFT + F"), hl.dsp.window.fullscreen({ mode = "maximized" }), "Windows: Maximise, keeping the bar")
bind(key("P"), hl.dsp.window.pseudo(), "Windows: Pseudo-tile")
bind(key("J"), hl.dsp.layout("togglesplit"), "Windows: Flip the split")
bind(key("M"), hl.dsp.exit(), "Windows: Quit Hyprland")

-- Screenshots (requires grim + slurp)
bind(
	key("SHIFT + S"),
	hl.dsp.exec_cmd('grim -g "$(slurp)" - | tee ~/Pictures/Screenshots/$(date +%Y%m%d_%H%M%S).png | wl-copy'),
	"Screenshots: Pick an area"
)
bind("Print", hl.dsp.exec_cmd("grim - | tee ~/Pictures/Screenshots/$(date +%Y%m%d_%H%M%S).png | wl-copy"), "Screenshots: Whole screen")

-- Focus / move windows with arrows
for _, dir in ipairs({ "left", "right", "up", "down" }) do
	bind(key(dir), hl.dsp.focus({ direction = dir }), "Windows: Focus " .. dir)
	bind(key("CTRL + " .. dir), hl.dsp.window.move({ direction = dir }), "Windows: Move " .. dir)
end

-- Workspaces 1-10
for i = 1, 10 do
	local k = i % 10
	bind(key(k), hl.dsp.focus({ workspace = i }), "Workspaces: Go to workspace " .. i)
	bind(key("SHIFT + " .. k), hl.dsp.window.move({ workspace = i }), "Workspaces: Send window to workspace " .. i)
end

-- Special workspace (scratchpad) — SUPER+SHIFT+S is reserved for screenshots
bind(key("S"), hl.dsp.workspace.toggle_special("magic"), "Workspaces: Scratchpad")

-- Scroll through workspaces
bind(key("mouse_down"), hl.dsp.focus({ workspace = "e+1" }), "Workspaces: Next (scroll)")
bind(key("mouse_up"), hl.dsp.focus({ workspace = "e-1" }), "Workspaces: Previous (scroll)")

-- Move/resize with mouse
bind(key("mouse:272"), hl.dsp.window.drag(), "Windows: Drag to move", { mouse = true })
bind(key("mouse:273"), hl.dsp.window.resize(), "Windows: Drag to resize", { mouse = true })

-- Multimedia keys (with quickshell OSD)
local media = { locked = true, repeating = true }
bind(
	"XF86AudioRaiseVolume",
	hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+ && qs ipc call osd volume"),
	"Media keys: Volume up",
	media
)
bind(
	"XF86AudioLowerVolume",
	hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%- && qs ipc call osd volume"),
	"Media keys: Volume down",
	media
)
bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle && qs ipc call osd volume"), "Media keys: Mute", media)
bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), "Media keys: Mute microphone", media)
bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+ && qs ipc call osd brightness"), "Media keys: Brightness up", media)
bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%- && qs ipc call osd brightness"), "Media keys: Brightness down", media)

-- Requires playerctl
bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), "Media keys: Next track", { locked = true })
bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), "Media keys: Play or pause", { locked = true })
bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), "Media keys: Play or pause", { locked = true })
bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), "Media keys: Previous track", { locked = true })

--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

-- Ignore maximize requests from apps
hl.window_rule({
	name = "suppress-maximize",
	match = { class = ".*" },
	suppress_event = "maximize",
})

-- Settings window and its file chooser float in the middle
hl.window_rule({
	name = "float-settings",
	match = { title = "^Shizuku Settings$" },
	float = true,
	center = true,
})
hl.window_rule({
	name = "float-zenity",
	match = { class = "^(zenity|org.gnome.Zenity)$" },
	float = true,
	center = true,
})

-- Float the xdg portal file pickers
hl.window_rule({
	name = "float-file-pickers",
	match = { class = "xdg-desktop-portal-gtk" },
	float = true,
})

-- Spotify — subtle transparency so the blurred wallpaper bleeds through
hl.window_rule({
	name = "spotify-opacity",
	match = { class = "Spotify" },
	opacity = "0.60 0.50",
})

-- Blur behind the Quickshell bar / launcher / popups
hl.layer_rule({
	name = "quickshell-blur",
	match = { namespace = "quickshell" },
	blur = true,
	ignore_alpha = 0.3,
})
hl.layer_rule({
	name = "quickshell-overview-blur",
	match = { namespace = "quickshell-overview" },
	blur = true,
})
hl.layer_rule({
	name = "quickshell-notes-blur",
	match = { namespace = "quickshell-notes" },
	blur = true,
})
-- light/dark transition: the frozen snapshot must appear instantly, no pop-in
hl.layer_rule({
	name = "quickshell-mode-noanim",
	match = { namespace = "quickshell-mode" },
	no_anim = true,
})
hl.layer_rule({
	name = "quickshell-entrance-noanim",
	match = { namespace = "quickshell-entrance" },
	no_anim = true,
})
hl.layer_rule({
	name = "quickshell-polkit-blur",
	match = { namespace = "quickshell-polkit" },
	blur = true,
})

-- Floating dialogs: centered, sensible size
hl.window_rule({
	name = "float-dialogs",
	match = { class = "^(nm-connection-editor|blueman-manager|pavucontrol|org.pulseaudio.pavucontrol|nwg-displays)$" },
	float = true,
	size = { 900, 600 },
	center = true,
})

-- Terminals & file managers get a touch of see-through
hl.window_rule({
	name = "files-opacity",
	match = { class = "^(org.gnome.Nautilus|thunar)$" },
	opacity = "0.94 0.88",
})

-- Border colours generated from the current wallpaper (quickshell/scripts/wallpaper.py)
pcall(dofile, os.getenv("HOME") .. "/.cache/shizuku/hypr-colors.lua")

-- Display settings kept from the shell's Displays page (overrides the block at the top)
pcall(dofile, os.getenv("HOME") .. "/.config/hypr/monitors.lua")

-- Look and input chosen in Settings (nil entries leave the values above alone)
local look, input = prefs.look or {}, prefs.input or {}
local edge = look.gaps_out
hl.config({
	general = {
		gaps_in = look.gaps_in,
		gaps_out = edge and { top = math.floor(edge / 2), right = edge, bottom = edge, left = edge },
		border_size = look.border_size,
	},
	decoration = {
		rounding = look.rounding,
		inactive_opacity = look.inactive_opacity,
		blur = { enabled = look.blur, size = look.blur_size },
	},
	animations = { enabled = look.animations },
	input = {
		sensitivity = input.sensitivity,
		repeat_rate = input.repeat_rate,
		repeat_delay = input.repeat_delay,
		touchpad = {
			natural_scroll = input.natural_scroll,
			tap_to_click = input.tap_to_click,
			disable_while_typing = input.disable_while_typing,
		},
	},
})

-- Battery saver: no blur, shadows, shader or animations, and a 60 Hz screen
if prefs.saver then
	hl.config({
		decoration = { blur = { enabled = false }, shadow = { enabled = false }, screen_shader = "" },
		animations = { enabled = false },
	})
	for _, m in ipairs(prefs.saverMonitors or {}) do
		hl.monitor(m)
	end
end
