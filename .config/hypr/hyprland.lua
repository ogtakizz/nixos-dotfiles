----------------
--- MONITORS ---
----------------

hl.monitor({
  output = "eDP-1",
  mode = "1920x1080@60",
  position = "0x0",
  scale = 1,
})

hl.monitor({
  output = "HDMI-A-1",
  mode = "1920x1080@60",
  position = "1920x0",
  scale = 1.2,
})


----------------
--- PROGRAMS ---
----------------

Terminal = "ghostty"
FileManager = "luciole"
Browser = "zen-beta"
local gsr = os.getenv("HOME") .. "/mysystem/scripts/start-gsr.sh"
local colors = require("colors")

-----------------
--- AUTOSTART ---
-----------------

hl.on("hyprland.start", function()
  hl.exec_cmd("dms run --session")
  hl.exec_cmd("easyeffects &")
  hl.exec_cmd("awww-daemon &")
  hl.exec_cmd(gsr)
end)


-----------------------------
--- ENVIRONMENT VARIABLES ---
-----------------------------

hl.env("XCURSOR_THEME", "Bibata-Modern-Ice")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "12")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")
hl.env("XDG_CURRENT_SESSION", "Hyprland")
hl.env("GDK_BACKEND", "wayland,x11,*")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("LANG", "pt_BR.UTF-8")
hl.env("LC_ALL", "pt_BR.UTF-8")
hl.env("GDK_WAYLAND_DISABLE", "ext_background_effect_manager_v1") 

---------------------
--- LOOK AND FEEL ---
---------------------

hl.config({
  general = {
    gaps_in = 0,
    gaps_out = 5,
    
    border_size = 1,

    col = {
      active_border = { colors = {  colors.primary, colors.secondary  }, angle = 45},
      inactive_border = colors.outline_variant,
    },

    resize_on_border = false,

    allow_tearing = false,

    layout = "dwindle",
  },

  decoration = {
    rounding = 0,
    rounding_power = 1,

    active_opacity = 1.0,
    inactive_opacity = 0.9,

    shadow = {
      enabled = true,
      range = 4,
      render_power = 3,
      color = colors.shadow,
    },

    blur = {
      enabled = true,
      size = 8,
      passes = 2,
      vibrancy = 0.1696,
      ignore_opacity = true,
    },
  },
  
  animations = {
    enabled = true,
  },
})

hl.curve("easeOutQuint",    { type = "bezier", points = { {0.23, 1},    {0.32, 1}  } })
hl.curve("easeInOutCubic",  { type = "bezier", points = { {0.65, 0.05}, {0.36, 1}  } })
hl.curve("linear",          { type = "bezier", points = { {0, 0},       {1, 1}     } })
hl.curve("almostLinear",    { type = "bezier", points = { {0.5, 0.5},   {0.75, 1}  } })
hl.curve("quick",           { type = "bezier", points = { {0.15, 0},    {0.1, 1}   } })
hl.curve("easy",            { type = "spring", mass = 1, stiffness = 71.2633, dampening = 15.8273644  })

hl.animation({ leaf = "global",         enabled = true, speed = 10,   bezier = "default" })
hl.animation({ leaf = "border",         enabled = true, speed = 5.39, bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",        enabled = true, speed = 4.79, spring = "easy",   style = "slide" })
hl.animation({ leaf = "windowsIn",      enabled = true, speed = 2,    spring = "easy",   style = "slide" })
hl.animation({ leaf = "windowsOut",     enabled = true, speed = 1.5,  bezier = "linear", style = "slide" })
hl.animation({ leaf = "fadeIn",         enabled = true, speed = 1.73, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",        enabled = true, speed = 1.46, bezier = "almostLinear" })
hl.animation({ leaf = "fade",           enabled = true, speed = 3.03, bezier = "quick" })
hl.animation({ leaf = "layers",         enabled = true, speed = 3.81, bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn",       enabled = true, speed = 4,    bezier = "easeOutQuint",  style = "fade" })
hl.animation({ leaf = "layersOut",      enabled = true, speed = 1.5,  bezier = "linear",        style = "fade" })
hl.animation({ leaf = "fadeLayersIn",   enabled = true, speed = 1.79, bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut",  enabled = true, speed = 1.39, bezier = "almostLinear" })
hl.animation({ leaf = "workspaces",     enabled = true, speed = 2,    bezier = "almostLinear",  style = "slide" })
hl.animation({ leaf = "workspacesIn",   enabled = true, speed = 2,    bezier = "almostLinear",  style = "slide" })
hl.animation({ leaf = "workspacesOut",  enabled = true, speed = 2,    bezier = "almostLinear",  style = "slide" })
hl.animation({ leaf = "zoomFactor",     enabled = true, speed = 7,    bezier = "quick" })

hl.config({
  dwindle = {
    preserve_split = true,
  },
})

hl.config({
  master = {
    new_status = "master",
  },
})

hl.config({
  scrolling = {
    fullscreen_on_one_column = true,
  },
})

--------------------
--- WINDOW RULES ---
--------------------

hl.window_rule({
    no_focus = true,
    match = {
        class = "^$",
        title = "^$",
        xwayland = true,
    },
})

hl.window_rule({
    suppress_event = "maximize",
    match = {
        class = ".*"
    },
})

hl.on("monitor.added",   function(m) hl.exec_cmd(gsr) end)

hl.on("monitor.removed", function(m) hl.exec_cmd(gsr) end)


-------------
--- INPUT ---
-------------

hl.config({
  input = {
    kb_layout = "us, br",
    kb_variant = "",
    kb_model = "",
    kb_options = "grp:win_space_toggle",
    kb_rules = "",

    follow_mouse = 1,

    sensitivity = 0,

    touchpad = {
      natural_scroll = false,
      disable_while_typing = false,
    },
  },
})

hl.gesture({
  fingers = 3,
  direction = "horizontal",
  action = "workspace"
})

-------------
--- BINDS ---
-------------
dofile(os.getenv("HOME") .. "/.config/hypr/binds.lua")
