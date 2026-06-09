local colors = require("mocha")

hl.config({
    general = {
        border_size = 1,
        gaps_in = 1.5,
        gaps_out = 2,

        snap = {
            enabled = true,
            respect_gaps = true,
        },

        col = {
            inactive_border = colors.overlay0,
            active_border = {
                colors = {
                    colors.mauve,
                    colors.pink,
                },
                angle = 45,
            },
        },
        allow_tearing = true,
    },

    decoration = {
        rounding = 5,

        blur = {
            enabled = false,
        },

        shadow = {
            enabled = false,
        }
    },
})

hl.curve("easeOutQuint",   { type = "bezier", points = { {0.23, 1},    {0.32, 1}    } })
hl.curve("easeInOutCubic", { type = "bezier", points = { {0.65, 0.05}, {0.36, 1}    } })
hl.curve("linear",         { type = "bezier", points = { {0, 0},       {1, 1}       } })
hl.curve("almostLinear",   { type = "bezier", points = { {0.5, 0.5},   {0.75, 1}    } })
hl.curve("quick",          { type = "bezier", points = { {0.15, 0},    {0.1, 1}     } })

hl.curve("easy",           { type = "spring", mass = 1, stiffness = 71.2633, dampening = 15.8273644 })

hl.animation({ leaf = "global",        enabled = true,  speed = 6.67,  bezier = "default" })
hl.animation({ leaf = "border",        enabled = true,  speed = 3.59,  bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",       enabled = true,  speed = 3.19,  spring = "easy" })
hl.animation({ leaf = "windowsIn",     enabled = true,  speed = 2.73,  spring = "easy",          style = "popin 87%" })
hl.animation({ leaf = "windowsOut",    enabled = true,  speed = 0.99,  bezier = "linear",        style = "popin 87%" })
hl.animation({ leaf = "fadeIn",        enabled = true,  speed = 1.15,  bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",       enabled = true,  speed = 0.97,  bezier = "almostLinear" })
hl.animation({ leaf = "fade",          enabled = true,  speed = 2.02,  bezier = "quick" })
hl.animation({ leaf = "layers",        enabled = true,  speed = 2.54,  bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn",      enabled = true,  speed = 2.67,  bezier = "easeOutQuint",  style = "fade" })
hl.animation({ leaf = "layersOut",     enabled = true,  speed = 1.00,  bezier = "linear",        style = "fade" })
hl.animation({ leaf = "fadeLayersIn",  enabled = true,  speed = 1.19,  bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true,  speed = 0.93,  bezier = "almostLinear" })
hl.animation({ leaf = "workspaces",    enabled = true,  speed = 1.29,  bezier = "almostLinear",  style = "fade" })
hl.animation({ leaf = "workspacesIn",  enabled = true,  speed = 0.81,  bezier = "almostLinear",  style = "fade" })
hl.animation({ leaf = "workspacesOut", enabled = true,  speed = 1.29,  bezier = "almostLinear",  style = "fade" })
hl.animation({ leaf = "zoomFactor",    enabled = true,  speed = 4.67,  bezier = "quick" })

hl.window_rule({
    name  = "no-gaps-f1",
    match = {
        float = false,
        workspace = "f[1]",
    },
    border_size = 0,
    rounding    = 0,
})
hl.window_rule({
    -- Ignore maximize requests from all apps. You'll probably like this.
    name = "suppress-maximize-events",
    match = {
        class = ".*",
    },
    suppress_event = "maximize",
})
hl.window_rule({
    -- Fix some dragging issues with XWayland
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
    match = {
        content = "game",
    },
    immediate = true,
})

hl.workspace_rule({
    workspace = "w[tv1]",
    gaps_out = 0,
    gaps_in = 0,
})
hl.workspace_rule({
    workspace = "f[1]",
    gaps_out = 0,
    gaps_in = 0,
})

hl.config({
    dwindle = {
        preserve_split = true,
    },
    master = {
        new_status = "master",
    },
    scrolling = {
        fullscreen_on_one_column = true,
    },
    misc = {
        disable_splash_rendering = true,
        force_default_wallpaper = 0,
    },
    binds = {
        workspace_back_and_forth = true,
        hide_special_on_workspace_change = true,
    },
    xwayland = {
        force_zero_scaling = true,
    },
    render = {
        direct_scanout = 1,
        new_render_scheduling = true,
        non_shader_cm = 0,
    }
})
