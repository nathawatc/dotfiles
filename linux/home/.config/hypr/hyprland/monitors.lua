local home = os.getenv("HOME")

hl.monitor({
    output = "desc:Lenovo Group Limited 0x9159",
    mode = "preferred",
    position = "192x0",
    scale = "1.2",
    bitdepth = 10,
    vrr = 1,
    icc = home .. "/.local/share/icc/LEN160WUXGA D6500 2.2 F-S XYZLUT+MTX.icc"
})

hl.monitor({
    output = "desc:Lenovo Group Limited L22i-40 UNW0YL8L",
    mode = "1920x1080@74.97",
    position = "auto-up",
    scale = "auto",
    vrr = 1,
    icc = home .. "/.local/share/icc/L22i-40 80cdm2 D6500 2.2 VF-S XYZLUT+MTX.icc"
})
