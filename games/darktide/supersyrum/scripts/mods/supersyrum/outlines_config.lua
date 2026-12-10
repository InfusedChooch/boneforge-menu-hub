return {
    default_range = 45,
    palette = {
        { id = "violet", rgb = { 0.72, 0.32, 1 } },
        { id = "amber", rgb = { 1, 0.6, 0.08 } },
        { id = "cyan", rgb = { 0.05, 0.85, 1 } },
        { id = "white", rgb = { 1, 1, 1 } },
        { id = "red", rgb = { 1, 0.15, 0.18 } },
        { id = "lime", rgb = { 0.48, 1, 0.17 } },
    },
    -- Emperor Vision 1.3 default palette (N17rix), expressed as RGB bytes.
    emperor_vision_colors = {
        captain = { 255, 140, 0 },
        monstrosity = { 180, 0, 255 },
        daemonhost = { 255, 0, 180 },
        disabler = { 255, 255, 0 },
        sniper = { 255, 0, 0 },
        specialist = { 255, 0, 255 },
        ranged_elite = { 0, 255, 120 },
        melee_elite = { 0, 120, 255 },
        neutral = { 200, 200, 200 },
        ranged_regular = { 190, 110, 60 },
        melee_regular = { 150, 60, 60 },
    },
    categories = {
        { id = "boss", color = "violet", enabled = true },
        { id = "elite", color = "amber", enabled = true },
        { id = "special", color = "cyan", enabled = true },
        { id = "regular", color = "white", enabled = false },
    },
}
