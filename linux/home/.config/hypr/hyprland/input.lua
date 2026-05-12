hl.config({
    input = {
        kb_layout = "us,th",
        kb_options = "grp:win_space_toggle",
        numlock_by_default = true,
        accel_profile = "flat",

        touchpad = {
            natural_scroll = true,
        }
    }
})

hl.device({
    name = "elan06fa:00-04f3:327e-touchpad",
    accel_profile = "adaptive",
    scroll_factor = 0.5,
})

hl.gesture({
    fingers = 3,
    direction = "horizontal",
    action = "workspace",
})

hl.gesture({
    fingers = 3,
    direction = "up",
    action = "special",
    args = "togglespecialworkspace, ",
})

hl.gesture({
    fingers = 3,
    direction = "down",
    action = "special",
    args = "togglespecialworkspace, ",
})

hl.gesture({
    fingers = 3,
    direction = "pinchout",
    action = "move",
})

hl.gesture({
    fingers = 4,
    direction = "horizontal",
    action = "workspace",
})

hl.gesture({
    fingers = 4,
    direction = "pinchout",
    action = "move",
})
