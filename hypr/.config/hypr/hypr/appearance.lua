-- Visual options and layouts. Animations live in animations.lua.

hl.config({
    general = {
        gaps_in = 3,
        gaps_out = 5,
        border_size = 2,
        col = {
            active_border = "rgb(a9b665)",
            inactive_border = "rgb(3c3836)",
        },
        layout = "dwindle",
        allow_tearing = false,
    },

    decoration = {
        rounding = 3,
        blur = {
            enabled = true,
            size = 3,
            passes = 3,
            new_optimizations = true,
            ignore_opacity = true,
            noise = 0,
        },
    },

    dwindle = {
        preserve_split = true,
    },

    misc = {
        force_default_wallpaper = -1,
        allow_session_lock_restore = true,
    },

    xwayland = {
        -- Render XWayland apps at native pixels instead of upscaling on fractional outputs.
        force_zero_scaling = true,
    },
})
