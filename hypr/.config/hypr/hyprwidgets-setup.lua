-- written by `hyprwidgets setup`; run it again to change this, or edit it freely

hl.on("hyprland.start", function()
    hl.exec_cmd("hyprwidgets")
end)

hl.layer_rule({
    name         = "hyprwidgets-blur",
    match        = { namespace = "^hyprwidgets$" },
    blur         = true,
    ignore_alpha = 0.2,
    no_anim      = true,
})

hl.window_rule({
    name   = "hyprwidgets-settings",
    match  = { class = "^ch\\.elyesghazel\\.hyprwidgets\\.settings$" },
    float  = true,
    size   = "920 660",
    center = true,
})
