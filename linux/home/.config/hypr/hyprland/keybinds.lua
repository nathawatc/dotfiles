local terminal = "foot"
local fileManager = "thunar"
local menu = "fuzzel"

local home = os.getenv("HOME")
local screenshot_path = home .. "/รูปภาพ/ภาพหน้าจอ/screenshot_$(date +'%Y-%m-%d_%H-%M-%S').jpg"

local mainMod = "SUPER"

hl.bind(mainMod .. " + Q", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + C", hl.dsp.window.close())
hl.bind(mainMod .. " + M", hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"))
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + R", hl.dsp.exec_cmd(menu))
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo())
hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit"))

local directions = {
    { key = "left", focus = "left", dispatch = "l" },
    { key = "right", focus = "right", dispatch = "r" },
    { key = "up", focus = "up", dispatch = "u" },
    { key = "down", focus = "down", dispatch = "d" },
}

for _, direction in ipairs(directions) do
    hl.bind(mainMod .. " + " .. direction.key, hl.dsp.focus({ direction = direction.focus }))
    hl.bind(mainMod .. " + SHIFT + " .. direction.key, hl.dsp.window.move({ direction = direction.dispatch }))
    hl.bind(mainMod .. " + CTRL + " .. direction.key, hl.dsp.window.swap({ direction = direction.dispatch }))
end

hl.bind(mainMod .. " + G", hl.dsp.group.toggle())
hl.bind(mainMod .. " + N", hl.dsp.group.next())
hl.bind(mainMod .. " + P", hl.dsp.group.prev())

-- Move active window to a workspace with mainMod + SHIFT + [0-9]
for i = 1, 10 do
    local key = i % 10 -- 10 maps to key 0
    hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ workspace = i}))
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Special workspace
hl.bind(mainMod .. " + S", hl.dsp.workspace.toggle_special(""))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:" }))

hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

local function ashell_cmd(command, fallback)
    return "ashell msg " .. command .. "; " ..
        "status=$?; " ..
        "if [ \"$status\" -eq 111 ]; then " .. fallback .. "; else exit \"$status\"; fi"
end

hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd(ashell_cmd("volume-up", "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+")), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd(ashell_cmd("volume-down", "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-")), { locked = true, repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd(ashell_cmd("volume-toggle-mute", "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle")), { locked = true, repeating = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd(ashell_cmd("microphone-toggle-mute", "flock -n /tmp/micmute-$UID.lock -c 'wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle && sleep 0.2; rm -f /tmp/micmute-$UID.lock'")), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp",  hl.dsp.exec_cmd(ashell_cmd("brightness-up", home .. "/.config/hypr/scripts/zlux u")), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(ashell_cmd("brightness-down", home .. "/.config/hypr/scripts/zlux d")), { locked = true, repeating = true })

-- Touchpad toggle
local touchpad = {
    name = "elan06fa:00-04f3:327e-touchpad",
    enabled = true,
}

hl.device(touchpad)

hl.bind("XF86TouchpadToggle", function()
    touchpad.enabled = not touchpad.enabled
    hl.device(touchpad)

    hl.notification.create({
        text = "Touchpad " .. (touchpad.enabled and "enabled" or "disabled"),
        timeout = 1000,
        icon = touchpad.enabled and "ok" or "warning",
    })
end, {
    description = "Toggle Touchpad",
})

-- firefox
hl.bind(mainMod .. " + B", hl.dsp.exec_cmd("firefox"))
hl.bind(mainMod .. " + SHIFT + B", hl.dsp.exec_cmd("firefox --private-window"))

-- Copilot key
hl.bind(mainMod .. " + SHIFT + F23", hl.dsp.exec_cmd("firefox chatgpt.com"), { ignore_mods = true })

-- Screen lock
hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("pidof waylock || waylock -init-color 0x585b70 -input-color 0xcba6f7 -fail-color 0xf38ba8"))

-- Screenshots
local function screenshot_cmd(geometry_cmd, message)
    local geometry_arg = ""

    if geometry_cmd ~= nil and geometry_cmd ~= "" then
        geometry_arg = "-g \"$(" .. geometry_cmd .. ")\" "
    end

    return
        "mkdir -p \"$(dirname \"" .. screenshot_path .. "\")\" && " ..
        "grim -t jpeg -q 95 " .. geometry_arg .. "\"" .. screenshot_path .. "\" && " ..
        "notify-send -u low -a \"Screenshot Saved\" \"" .. message .. "\""
end

local active_window_geometry =
    "hyprctl activewindow | awk '" ..
    "/^[[:space:]]*at:/ { split($2, a, \",\"); x=a[1]; y=a[2] } " ..
    "/^[[:space:]]*size:/ { split($2, s, \",\"); w=s[1]; h=s[2] } " ..
    "END { if (w > 0 && h > 0) printf \"%d,%d %dx%d\\n\", x, y, w, h; else exit 1 }" ..
    "'"

hl.bind("PRINT", hl.dsp.exec_cmd(
    screenshot_cmd(nil, "Screen captured")
))

hl.bind(mainMod .. " + PRINT", hl.dsp.exec_cmd(
    screenshot_cmd(active_window_geometry, "Window captured")
))

hl.bind(mainMod .. " + SHIFT + PRINT", hl.dsp.exec_cmd(
    screenshot_cmd("slurp", "Region captured")
))

hl.bind(mainMod .. " + SHIFT + P", hl.dsp.exec_cmd("hyprmt -i eDP-1 -e HDMI-A-1 overlay"))
