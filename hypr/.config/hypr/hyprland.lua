-------------------------------------------------------------
-- HYPRLAND MAIN CONFIGURATION (LUA)
-- Converted from legacy hyprland.conf for Hyprland 0.55+
-------------------------------------------------------------

-- 1. MODULAR INCLUDES
-- Catppuccin Mocha colors
local colors = require("themes.mocha")

-- Hardware & Monitors
require("nvidia")
require("monitors")

-- 2. BRAND & CUSTOM COLORS (CachyOS)
local cachylgreen = "rgba(82dcccff)"
local cachymgreen = "rgba(00aa84ff)"
local cachydgreen = "rgba(007d6fff)"
local cachylblue  = "rgba(01ccffff)"
local cachymblue  = "rgba(182545ff)"
local cachydblue  = "rgba(111826ff)"
local cachywhite  = "rgba(ffffffff)"
local cachygrey   = "rgba(ddddddff)"
local cachygray   = "rgba(798bb2ff)"

-- 3. DEFAULT PROGRAMS
local terminal    = "kitty"
local fileManager = "dolphin"
local menu        = "fuzzel"

-------------------------------------------------------------
-- 4. AUTOSTART (EXEC-ONCE)
-------------------------------------------------------------
hl.on("hyprland.start", function()
    -- Essential environment setup (Always first)
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP QT_QPA_PLATFORMTHEME")

    -- Services providing or relying on D-Bus
    hl.exec_cmd("swaync")
    hl.exec_cmd("/usr/lib/polkit-kde-authentication-agent-1")

    -- Hardware & Wallpaper backend
    hl.exec_cmd(os.getenv("HOME") .. "/.config/hypr/nvidia.sh")
    hl.exec_cmd("awww-daemon --format xrgb")
    hl.exec_cmd("sleep 0.5 && awww restore")

    -- Cursor setup
    hl.exec_cmd("hyprctl setcursor catppuccin-mocha-light-cursors 24")

    -- Waybar (with delay to prevent tray errors)
    hl.exec_cmd("sleep 1 && waybar")

    -- Clipboard history daemons
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
    hl.exec_cmd("wl-clip-persist --clipboard regular")

    -- Background daemons & utility services
    hl.exec_cmd("hypridle")
    hl.exec_cmd("vicinae server")
    hl.exec_cmd("[workspace special:audio silent; noinitialfocus] virtual-surround-manager")
    hl.exec_cmd("[workspace special:audio silent; noinitialfocus] jamesdsp")
    hl.exec_cmd("[workspace special:audio silent; noinitialfocus] qpwgraph -m")
    hl.exec_cmd("hyprsunset")
    hl.exec_cmd("pypr")
    hl.exec_cmd("batsignal -w 20 -c 15 -d 5")
    hl.exec_cmd("kdeconnect-indicator")
    hl.exec_cmd("wluma")
    hl.exec_cmd("hyprpm reload -n")

    -- Restore the persisted effect profile (Potato / Gamemode)
    hl.exec_cmd("sleep 1 && " .. os.getenv("HOME") .. "/.config/hypr/effect-profiles.sh boot")

    -- Eww desktop widgets + workspace auto-hide watcher
    hl.exec_cmd("eww daemon && sleep 0.5 && " .. os.getenv("HOME") .. "/.config/eww/scripts/hypr_watch.sh")
end)

-------------------------------------------------------------
-- 5. ENVIRONMENT VARIABLES
-------------------------------------------------------------
-- Native Wayland / Hyprcursor application layer
hl.env("HYPRCURSOR_THEME", "catppuccin-mocha-light-cursors")
hl.env("HYPRCURSOR_SIZE", "24")

-- Legacy XCursor application fallback layer (GTK / Flatpak apps)
hl.env("XCURSOR_THEME", "catppuccin-mocha-light-cursors")
hl.env("XCURSOR_SIZE", "24")

-- Toolkits (The 'Big Three')
hl.env("GDK_BACKEND", "wayland,x11,*")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("CLUTTER_BACKEND", "wayland")

-- Theming & Scaling
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("QT_AUTO_SCREEN_SCALE_FACTOR", "0")

-- System Integration
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")
hl.env("XDG_MENU_PREFIX", "arch-")
hl.env("MOZ_ENABLE_WAYLAND", "1")
hl.env("WLR_NO_HARDWARE_CURSORS", "1")
hl.env("GLFW_BACKEND", "wayland")
hl.env("FREETYPE_PROPERTIES", "cff:no-stem-darkening=0 autofitter:no-stem-darkening=0")

-------------------------------------------------------------
-- 6. LOOK AND FEEL
-------------------------------------------------------------
hl.config({
    general = {
        gaps_in  = 2,
        gaps_out = 10,
        border_size = 1,

        col = {
            active_border   = "rgba(" .. colors.mauveAlpha .. "ee)",
            inactive_border = "rgba(" .. colors.surface2Alpha .. "aa)",
        },

        resize_on_border = false,
        allow_tearing    = true,
        layout           = "dwindle",
    },



    cursor = {
        no_hardware_cursors = true,
    },

    misc = {
        vrr                     = 0,
        force_default_wallpaper = 0,
        disable_hyprland_logo   = true,
        font_family = "FantasqueSansM Nerd Font",
        splash_font_family = "JetBrainsMono Nerd Font",
        animate_manual_resizes = true,
        animate_mouse_windowdragging = true
    },

    decoration = {
        rounding       = 10,
        rounding_power = 2,

        active_opacity   = 1.0,
        inactive_opacity = 0.8,

        shadow = {
            enabled      = true,
            range        = 4,
            render_power = 3,
            color        = "rgba(" .. colors.crustAlpha .. "ee)",
        },

        motion_blur = {
            enabled = true,
            samples = 16
        },

        wobble = {
            enabled = true,
            mesh = 10,
            stiffness = 250,
            damping = 13,
            mass = 1
        },

        blur = {
            enabled            = true,
--             variant            = "acrylic",
            size               = 6,
            passes             = 2,
            ignore_opacity     = true,
            brightness         = 0.58,
            vibrancy           = 0.6,
            vibrancy_darkness  = 0.3,
            contrast           = 1.1,
            xray               = false,
            new_optimizations  = true,
            popups             = true,
            popups_ignorealpha = 0.1,
--             input_methods      = true
--             acrylic = {
--                 aberration = 0.02,
--                 bulb       = 64.0,
--                 clarity    = 0.5,
--                 refraction = 24.0,
--                 tint       = 0x14EEF5FF
--             }
        },
    },

    dwindle = {
        preserve_split = true,
    },

    master = {
        new_status = "master",
    },

    input = {
        kb_layout      = "us",
        numlock_by_default = true,
        follow_mouse   = 1,
        mouse_refocus  = true,
        sensitivity    = -0.1,

        touchpad = {
            natural_scroll          = true,
            scroll_factor           = 0.34,
            middle_button_emulation = true,
        },
    },

    gestures = {
        workspace_swipe_invert     = true,
        workspace_swipe_distance   = 300,
        workspace_swipe_create_new = true,
    },

    animations = {
        enabled = true,
    },

    group = {
        groupbar = {
            enabled = true
        }
    },

    binds = {
        workspace_back_and_forth = true,
--         workspace_center_on = 1
    },

    plugin = {
        hyprexpo = {
            columns            = 3,
--             gap_size           = 48,
            gaps_out           = 0,
            bg_col             = "rgba(111111ff)",
            workspace_method   = "center current",
--             enable_gestures    = true,
            gesture_fingers    = 3,
            gesture_distance   = 200,
            gesture_direction  = "vertical",
            label_enable       = 1,
            border_width       = 2,
            dynamic_grid       = 1,
            wallpaper_bg       = 1,
            label_size         = 48,
            tile_rounding      = 10,
            tile_rounding_power = 2,
            tile_rounding_focus = 0,
        }
    }
})

-- Touchpad gesture
hl.gesture({
    fingers   = 3,
    direction = "horizontal",
    action    = "workspace",
})

-- Per-device input config
hl.device({
    name        = "epic-mouse-v1",
    sensitivity = -0.5,
})

-------------------------------------------------------------
-- 7. ANIMATIONS & CURVES
-------------------------------------------------------------
-- Curves
hl.curve("easeOutQuint",   { type = "bezier", points = { {0.23, 1},    {0.32, 1}    } })
hl.curve("easeInOutCubic", { type = "bezier", points = { {0.65, 0.05}, {0.36, 1}    } })
hl.curve("linear",         { type = "bezier", points = { {0, 0},       {1, 1}       } })
hl.curve("almostLinear",   { type = "bezier", points = { {0.5, 0.5},   {0.75, 1}    } })
hl.curve("quick",          { type = "bezier", points = { {0.15, 0},    {0.1, 1}     } })
hl.curve("easeOutCubic",   { type = "bezier", points = { {0.33, 1},    {0.68, 1}    } })
hl.curve("overshot",       { type = "bezier", points = { {0.05, 0.9},  {0.1, 1.05}  } })
hl.curve("fluent_decel",   { type = "bezier", points = { {0.1, 1},     {0, 1}       } })
hl.curve("easeOutBack",    { type = "bezier", points = { {0.34, 1.3},  {0.64, 1}    } })
hl.curve("bounce",         { type = "bezier", points = { {0, 1.1},     {0.1, 1.1}   } })
hl.curve("md3_spring",     { type = "bezier", points = { {0.05, 0.9},  {0.1, 1.08}  } })
hl.curve("md3_decel",      { type = "bezier", points = { {0.05, 0.7},  {0.1, 1.0}   } })
hl.curve("md3_accel",      { type = "bezier", points = { {0.3, 0.0},   {0.8, 0.15}  } })
hl.curve("easeOutQuart",   { type = "bezier", points = { {0.25, 1},    {0.5, 1}     } })
hl.curve("spring",         { type = "bezier", points = { {0.34, 1.56}, {0.64, 1}    } })

-- Animations
hl.animation({ leaf = "global",           enabled = true, speed = 10,  bezier = "default" })
hl.animation({ leaf = "zoomFactor",       enabled = true, speed = 7,   bezier = "quick" })
hl.animation({ leaf = "windows",          enabled = true, speed = 4.2, bezier = "md3_spring", style = "popin 80%" })
hl.animation({ leaf = "windowsIn",        enabled = true, speed = 4.2, bezier = "md3_spring", style = "popin 80%" })
hl.animation({ leaf = "windowsOut",       enabled = true, speed = 2.5, bezier = "md3_accel",  style = "popin 90%" })
hl.animation({ leaf = "windowsMove",      enabled = true, speed = 4.5, bezier = "md3_spring" })
hl.animation({ leaf = "workspaces",       enabled = true, speed = 4.5, bezier = "md3_spring", style = "slide" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 4,   bezier = "md3_spring", style = "slidevert" })
hl.animation({ leaf = "fade",             enabled = true, speed = 3,   bezier = "md3_decel" })
hl.animation({ leaf = "border",           enabled = true, speed = 4,   bezier = "md3_decel" })
hl.animation({ leaf = "layersIn",         enabled = true, speed = 4,   bezier = "md3_spring", style = "slide top" })
hl.animation({ leaf = "layersOut",        enabled = true, speed = 2.5, bezier = "md3_accel",  style = "slide top" })
hl.animation({ leaf = "fadeLayersIn",     enabled = true, speed = 3,   bezier = "easeOutQuart" })
hl.animation({ leaf = "fadeLayersOut",    enabled = true, speed = 2,   bezier = "md3_accel" })
hl.animation({ leaf = "layers",           enabled = true, speed = 4,   bezier = "spring",     style = "slide" })

-------------------------------------------------------------
-- 8. KEYBINDINGS
-------------------------------------------------------------
local mainMod = "SUPER"

-- All binds go through this helper. It keeps descriptions/flags consistent
-- and warns about duplicate keys (Hyprland keys are case-insensitive, so
-- "tab" and "Tab" are the same key).
local _seenBinds = {}
local function bind(keys, dispatcher, opts)
    opts = opts or {}
    local id = keys:lower():gsub("%s+", "")
    if _seenBinds[id] then
        print(("[hyprland] WARNING: duplicate keybind '%s'"):format(keys))
    end
    _seenBinds[id] = true
    return hl.bind(keys, dispatcher, opts)
end

-- App launchers -------------------------------------------------
local launchers = {
    { "Q",         hl.dsp.exec_cmd(terminal),            "Terminal (kitty)" },
    { "W",         hl.dsp.exec_cmd("matuwall"),          "Wallpaper picker (matuwall)" },
    { "E",         hl.dsp.exec_cmd(fileManager),         "File manager (dolphin)" },
    { "P",         hl.dsp.exec_cmd("wlogout"),           "Power menu (wlogout)" },
    { "M",         hl.dsp.exec_cmd("pypr toggle spotify"), "Spotify scratchpad" },
    { "SHIFT + R", hl.dsp.exec_cmd(menu),                "App launcher (fuzzel)" },
    { "SHIFT + D", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.config/eww/scripts/panel_menu.sh"), "Eww panel layout menu" },
}
for _, b in ipairs(launchers) do
    bind(mainMod .. " + " .. b[1], b[2], { description = b[3] })
end

-- Vicinae --------------------------------------------------------
local vicinae = {
    { "R",      'vicinae deeplink "vicinae://launch/system/run"',                              "Vicinae: run command" },
    { "V",      'vicinae deeplink "vicinae://launch/clipboard/history"',                       "Vicinae: clipboard history" },
    { "Return", 'vicinae deeplink "vicinae://launch/core/search-emojis"',                      "Vicinae: emoji search" },
    { "slash",  'vicinae deeplink "vicinae://launch/files/search"',                            "Vicinae: file search" },
    { "period", 'vicinae deeplink "vicinae://launch/@josephschmitt/store.raycast.gif-search/search"', "Vicinae: GIF search" },
    { "space",  "vicinae toggle",                                                              "Vicinae: toggle launcher" },
}
for _, b in ipairs(vicinae) do
    bind(mainMod .. " + " .. b[1], hl.dsp.exec_cmd(b[2]), { description = b[3] })
end

-- Window control -------------------------------------------------
local windowBinds = {
    { "C",         hl.dsp.window.kill(),                                                 "Close window" },
    { "G",         hl.dsp.window.float({ action = "toggle" }),                           "Toggle floating" },
    { "Z",         hl.dsp.window.pseudo(),                                               "Toggle pseudo-tile" },
    { "D",         hl.dsp.layout("togglesplit"),                                         "Toggle split direction" },
    { "F",         hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }),  "Toggle maximize (keep gaps/bar)" },
    { "SHIFT + F", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }), "Toggle true fullscreen" },
}
for _, b in ipairs(windowBinds) do
    bind(mainMod .. " + " .. b[1], b[2], { description = b[3] })
end

-- Session / system (universal: still work inside submaps)
bind(mainMod .. " + ALT + O", hl.dsp.exit(),
     { description = "Exit Hyprland", submap_universal = true })
bind(mainMod .. " + L", hl.dsp.exec_cmd("loginctl lock-session"),
     { description = "Lock screen", submap_universal = true })
bind(mainMod .. " + N", hl.dsp.exec_cmd("swaync-client -t -sw"),
     { description = "Toggle notification center" })

-- UI reload & clipboard -----------------------------------------
bind(mainMod .. " + ALT + R",
     hl.dsp.exec_cmd("swaync-client -R && swaync-client -rs && sleep 2 && killall cava && sleep 2 && killall waybar && sleep 2 && waybar"),
     { description = "Reload waybar, swaync and cava", submap_universal = true })
bind(mainMod .. " + SHIFT + V",
     hl.dsp.exec_cmd("cliphist list | wofi --dmenu | cliphist decode | wl-copy"),
     { description = "Clipboard history (cliphist)" })

-- Screenshots (Satty) -------------------------------------------
bind("Print",
     hl.dsp.exec_cmd('grim -c -l 9 -s 1 -g "$(slurp)" - | satty --filename - --fullscreen --output-filename ~/Pictures/Screenshots/screenshot-%Y%m%d-%H%M%S.png'),
     { description = "Screenshot: select region", submap_universal = true })
bind(mainMod .. " + Print",
     hl.dsp.exec_cmd('grim -c -l 9 -s 1 - | satty --filename - --fullscreen --output-filename ~/Pictures/Screenshots/screenshot-%Y%m%d-%H%M%S.png'),
     { description = "Screenshot: full screen", submap_universal = true })
bind(mainMod .. " + SHIFT + Print",
     hl.dsp.exec_cmd('grim -g -c -l 9 -s 1 "$(slurp)" - | wl-copy'),
     { description = "Screenshot: region to clipboard", submap_universal = true })

-- Effect profiles ------------------------------------------------
-- Each key toggles its profile; pressing it again restores the normal config.
local effectProfiles = {
    { "ALT + F1", "potato",   "Toggle Potato Mode (low-end friendly, xray blur)" },
    { "ALT + F2", "gamemode", "Toggle Gamemode (maximum performance)" },
}
for _, p in ipairs(effectProfiles) do
    bind(mainMod .. " + " .. p[1],
         hl.dsp.exec_cmd(os.getenv("HOME") .. "/.config/hypr/effect-profiles.sh " .. p[2]),
         { description = p[3], submap_universal = true })
end

-- Special workspaces --------------------------------------------
-- key, workspace name, silent move (don't follow)
local specials = {
    { "H", "hidden", true  },
    { "A", "audio",  true  },
    { "S", "magic",  false },
}
for _, s in ipairs(specials) do
    bind(mainMod .. " + " .. s[1], hl.dsp.workspace.toggle_special(s[2]),
         { description = "Toggle special workspace: " .. s[2] })
    bind(mainMod .. " + SHIFT + " .. s[1],
         hl.dsp.window.move({ workspace = "special:" .. s[2], follow = not s[3] }),
         { description = "Move window to special workspace: " .. s[2] })
end

-- Workspace overview (hyprexpo) ----------------------------------
local function toggle_expo()
    if hl.plugin and hl.plugin.hyprexpo then
        hl.plugin.hyprexpo.expo("toggle")
    end
end

-- Kept so it can be toggled later with _expoBind:set_enabled(false)
local _expoBind = bind(mainMod .. " + tab", toggle_expo,
                       { description = "Workspace overview (hyprexpo)" })

-- Focus ----------------------------------------------------------
local focusDirs = { "left", "right", "up", "down" }
for _, dir in ipairs(focusDirs) do
    bind(mainMod .. " + " .. dir, hl.dsp.focus({ direction = dir }),
         { description = "Focus " .. dir })
end

-- Workspaces -----------------------------------------------------
for i = 1, 10 do
    local key = i % 10 -- 10 maps to key 0
    bind(mainMod .. " + " .. key,
         hl.dsp.focus({ workspace = i }),
         { description = ("Switch to workspace %d"):format(i) })
    bind(mainMod .. " + SHIFT + " .. key,
         hl.dsp.window.move({ workspace = i }),
         { description = ("Move window to workspace %d"):format(i) })
end

-- Scroll through existing workspaces -----------------------------
bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }),
     { description = "Next workspace (scroll)" })
bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }),
     { description = "Previous workspace (scroll)" })

-- Mouse drag/resize ----------------------------------------------
bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),
     { mouse = true, description = "Drag window" })
bind(mainMod .. " + mouse:273", hl.dsp.window.resize(),
     { mouse = true, description = "Resize window" })

-- Resize mode (modal submap) -------------------------------------
-- SUPER + ALT + S enters it; Esc / Enter / Q leaves it.
bind(mainMod .. " + ALT + S", hl.dsp.submap("resize"),
     { description = "Enter resize mode" })

hl.define_submap("resize", function()
    local step = 20
    bind("left",  hl.dsp.window.resize({ x = -step, y = 0, relative = true }), { repeating = true, description = "Resize: narrower" })
    bind("right", hl.dsp.window.resize({ x =  step, y = 0, relative = true }), { repeating = true, description = "Resize: wider" })
    bind("up",    hl.dsp.window.resize({ x = 0, y =  step, relative = true }), { repeating = true, description = "Resize: taller" })
    bind("down",  hl.dsp.window.resize({ x = 0, y = -step, relative = true }), { repeating = true, description = "Resize: shorter" })
    bind("Escape", hl.dsp.submap("reset"), { description = "Leave resize mode" })
    bind("Return", hl.dsp.submap("reset"), { description = "Leave resize mode" })
    bind("Q",      hl.dsp.submap("reset"), { description = "Leave resize mode" })
end)

-- Multimedia keys ------------------------------------------------
-- key, command, repeating, description
local mediaKeys = {
    { "XF86AudioRaiseVolume",  "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+", true,  "Volume up" },
    { "XF86AudioLowerVolume",  "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-",      true,  "Volume down" },
    { "XF86AudioMute",         "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle",     true,  "Mute output" },
    { "XF86AudioMicMute",      "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle",   true,  "Mute microphone" },
    { "XF86MonBrightnessUp",   "brightnessctl -e4 -n2 set 5%+",                  true,  "Brightness up" },
    { "XF86MonBrightnessDown", "brightnessctl -e4 -n2 set 5%-",                  true,  "Brightness down" },
    { "XF86AudioNext",         "playerctl next",                                 false, "Next track" },
    { "XF86AudioPrev",         "playerctl previous",                             false, "Previous track" },
    { "XF86AudioPlay",         "playerctl play-pause",                           false, "Play/pause" },
    { "XF86AudioPause",        "playerctl play-pause",                           false, "Play/pause" },
}
for _, m in ipairs(mediaKeys) do
    bind(m[1], hl.dsp.exec_cmd(m[2]), {
        locked           = true,
        repeating        = m[3],
        submap_universal = true,
        description      = m[4],
    })
end

-------------------------------------------------------------
-- 9. LAYER RULES
-------------------------------------------------------------
hl.layer_rule({
    name         = "dyn-island",
    animation    = "slide top",
    match        = { namespace = "rofi" },
    blur         = true,
    ignore_alpha = 0.1,
})

hl.layer_rule({
    name         = "wall-picker",
    animation    = "slide top",
    match        = { namespace = "matuwall" },
    blur         = true,
    ignore_alpha = 0.1,
})

hl.layer_rule({
    name         = "swaync-animation",
    animation    = "slide top",
    match        = { namespace = "swaync-control-center" },
    blur         = true,
    ignore_alpha = 0.01,
})

hl.layer_rule({
    name         = "vicinae-blur",
    match        = { namespace = "vicinae" },
    blur         = true,
    ignore_alpha = 0.1,
})

hl.layer_rule({
    name      = "vicinae-no-animation",
    animation = "popin 80%",
    match     = { namespace = "vicinae" },
})

hl.layer_rule({
    name         = "logout-panel",
    animation    = "fade",
    match        = { namespace = "logout_dialog" },
    blur         = true,
    ignore_alpha = 0.1,
})

hl.layer_rule({
    name  = "waybar",
    match = { namespace = "waybar" },
})

hl.layer_rule({
    name         = "eww-fade",
    animation    = "fadeLayers",
    match        = { namespace = "^eww-panel$" },
    blur         = true,
    ignore_alpha = 0.1,
})

-------------------------------------------------------------
-- 10. WINDOW RULES
-------------------------------------------------------------
-- General window utility rules
hl.window_rule({
    name           = "suppress-maximize-events",
    match          = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    name  = "scratchpad-blur",
    match = { workspace = "special:magic" },
    xray  = 0,
})

hl.window_rule({
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },
    no_focus = true,
})

hl.window_rule({
    name  = "move-hyprland-run",
    match = { class = "hyprland-run" },
    move  = "20 monitor_h-120",
    float = true,
})

hl.window_rule({
    name      = "transparent-zen",
    match     = { class = "^(zen)$" },
    opacity   = 1.0,
    workspace = "2 silent",
})

hl.window_rule({
    name    = "flameshot-selection-ui",
    match   = { class = "^(flameshot)$" },
    no_blur = true,
    float   = true,
    move    = "0 0",
    pin     = true,
})

-- Minecraft performance & bypass compositor sync
hl.window_rule({
    name           = "minecraft",
    immediate      = true,
    match          = { class = "(Minecraft)" },
    rounding       = 0,
    rounding_power = 1,
    decorate       = false,
    no_blur        = true,
    no_anim        = true,
    no_shadow      = true,
    opacity        = 1.0,
})

hl.window_rule({
    name           = "minecraft-1",
    immediate      = true,
    match          = { class = "^(minecraft-launcher)$" },
    rounding       = 0,
    rounding_power = 1,
    decorate       = false,
    no_blur        = true,
    no_anim        = true,
    no_shadow      = true,
    opacity        = 1.0,
})

hl.window_rule({
    name           = "minecraft-2",
    immediate      = true,
    match          = { class = "^(net-minecraft-launcher-Main)$" },
    rounding       = 0,
    rounding_power = 1,
    decorate       = false,
    no_blur        = true,
    no_anim        = true,
    no_shadow      = true,
    opacity        = 1.0,
})

hl.window_rule({
    name           = "minecraft-3",
    immediate      = true,
    match          = { class = "^(org-lwjgl-opengl-Display)$" },
    rounding       = 0,
    rounding_power = 1,
    decorate       = false,
    no_blur        = true,
    no_anim        = true,
    no_shadow      = true,
    opacity        = 1.0,
})

-- Gamescope / General gaming
hl.window_rule({
    name           = "saare-game",
    immediate      = true,
    match          = { initial_class = "(gamescope)" },
    rounding       = 0,
    rounding_power = 1,
    decorate       = false,
    no_blur        = true,
    no_anim        = true,
    no_shadow      = true,
    opacity        = 1.0,
})

-- Applications
hl.window_rule({
    name      = "discord-blur",
    match     = { class = "(discord)" },
    opacity   = "0.85 0.60",
    workspace = "5 silent",
})

hl.window_rule({
    name    = "kitty",
    match   = { class = "(kitty)" },
    opacity = 1.0,
    xray    = 0,
    border_size = 0
})

-- Audio workspace overlay panels
hl.window_rule({
    name      = "audiopanel",
    match     = { class = "(org.rncbc.qpwgraph)" },
    workspace = "special:audio silent",
})

hl.window_rule({
    name      = "audiopanel-2",
    match     = { class = "(jamesdsp)" },
    workspace = "special:audio silent",
})

hl.window_rule({
    name      = "audiopanel-3",
    match     = { class = "(de.berny23.virtual_surround_manager)" },
    workspace = "special:audio silent",
})

hl.window_rule({
    name      = "audiopanel-4",
    match     = { class = "(org.pulseaudio.pavucontrol)" },
    workspace = "special:audio silent",
})

-- Spotify Floating & Lyrics
hl.window_rule({
    name             = "spotify-lyrics",
    match            = { initial_class = "(chromium-browser)" },
    immediate        = true,
    float            = true,
    pin              = true,
    decorate         = false,
    render_unfocused = true,
    no_blur          = true,
    no_shadow        = true,
    no_anim          = true,
    opacity          = "2.0 1.0",
})

hl.window_rule({
    name  = "pypr-spotify",
    float = true,
    match = { class = "(spotify)" },
})

hl.window_rule({
    name  = "waydroid-float-and-size",
    float = true,
    match = { class = "(Waydroid)" },
    size  = "1280 720",
})

-- KDE Connect
hl.window_rule({
    name  = "kdeconnect",
    float = true,
    match = { class = "^(org.kde.kdeconnect.*)" },
})

hl.window_rule({
    name  = "kdeconnect-2",
    float = true,
    match = { class = "^(org.kde.kdeconnect-indicator)" },
})

hl.window_rule({
    name  = "kdeconnect-3",
    float = true,
    match = { class = "^(kdeconnect.*)" },
})

hl.window_rule({
    name  = "kdeconnect-4",
    float = true,
    match = { class = "(org.kde.kdeconnect.app)" },
})

hl.window_rule({
    name      = "gfn",
    immediate = true,
    match     = { class = "(GeForce Now)" },
})

-- System Popups, Dialogs & Picture-in-Picture
hl.window_rule({
    name  = "extra-1",
    match = { class = "^()$", title = "^(Picture in picture)$" },
    float = true,
})

hl.window_rule({
    name  = "extra-2",
    match = { class = "^()$", title = "^(Save File)$" },
    float = true,
})

hl.window_rule({
    name  = "extra-3",
    match = { class = "^()$", title = "^(Open File)$" },
    float = true,
})

hl.window_rule({
    name  = "extra-4-librewolf-pip",
    match = { class = "^(LibreWolf)$", title = "^(Picture-in-Picture)$" },
    float = true,
})

hl.window_rule({
    name  = "extra-4-blueman",
    match = { class = "^(blueman-manager)$" },
    float = true,
})

hl.window_rule({
    name  = "extra-5-portals",
    match = { class = "^(xdg-desktop-portal-gtk|xdg-desktop-portal-kde|xdg-desktop-portal-hyprland)(.*)$" },
    float = true,
})

hl.window_rule({
    name  = "extra-6-polkit",
    match = { class = "^(polkit-gnome-authentication-agent-1|hyprpolkitagent|org.org.kde.polkit-kde-authentication-agent-1)(.*)$" },
    float = true,
})

hl.window_rule({
    name  = "extra-7-cachyos",
    match = { class = "^(CachyOSHello)$" },
    float = true,
})

hl.window_rule({
    name  = "extra-8-pip",
    match = { title = "^(Picture-in-Picture)$" },
    float = true,
    size  = "960 540",
    move  = "75% 75%",
})

hl.window_rule({
    name  = "extra-9-steam",
    match = { class = "^()$", title = "^(Steam - Self Updater)$" },
    float = true,
})

hl.window_rule({
    name         = "extra-10-floating-border",
    match        = { float = true, workspace = "w[fv1-10]" },
    border_size  = 2,
    border_color = "rgb(" .. colors.blueAlpha .. ")",
    rounding     = 8,
})

hl.window_rule({
    name  = "eww-notes-editor",
    match = { title = "^(eww-notes-editor)$" },
    float = true,
    size  = "260 200",
    move  = "exact 284 360",
})

hl.window_rule({
    name  = "extra-11-popout",
    match = { initial_title = "^(.*Popout)$" },
    float = true,
    pin   = true,
    size  = "960 540",
    move  = "75% 75%",
})
