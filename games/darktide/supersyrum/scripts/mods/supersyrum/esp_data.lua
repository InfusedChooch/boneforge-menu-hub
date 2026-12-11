-- Adapted from gir489's ESP for SuperSyrum. See LICENSE.
local function category_for(breed)
    local tags = breed.tags or {}
    if breed.is_boss then
        return "boss"
    elseif tags.special then
        return "special"
    elseif tags.elite or tags.ritualist then
        return "elite"
    end
    return "regular"
end

local function emperor_color_for(category, tags)
    if category == "boss" then
        if tags.witch then return "daemonhost" end
        if tags.captain or tags.cultist_captain then return "captain" end
        return "monstrosity"
    elseif category == "special" then
        if tags.disabler then return "disabler" end
        if tags.sniper then return "sniper" end
        return tags.far and "ranged_elite" or "specialist"
    elseif tags.ritualist or tags.vanguard then
        return "neutral"
    elseif category == "elite" then
        return (tags.far or tags.close) and "ranged_elite" or "melee_elite"
    elseif tags.horde or tags.roamer then
        return tags.far and "ranged_regular" or "melee_regular"
    end
    return "neutral"
end

return {
    outlines = {
        category_for = category_for,
        emperor_color_for = emperor_color_for,
        default_range = 45,
        range_limits = { 5, 120 },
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
    },
	options = {
		widgets = {
			{
				setting_id = "draw_box",
				type = "checkbox",
				default_value = true,
			},
			{
				setting_id = "draw_name",
				type = "checkbox",
				default_value = true,
			},
			{
				setting_id = "boss_color_mode",
				type = "dropdown",
				default_value = "purple_red",
				options = {
					{text = "color_green_red", value = "green_red"},
					{text = "color_orange_red", value = "orange_red"},
					{text = "color_purple_red", value = "purple_red"},
					{text = "color_cyan_red", value = "cyan_red"},
					{text = "color_yellow_red", value = "yellow_red"},
					{text = "color_blue_red", value = "blue_red"},
					{text = "color_white_red", value = "white_red"},
					{text = "color_pink_red", value = "pink_red"},
				}
			},
			{
				setting_id = "elite_color_mode",
				type = "dropdown",
				default_value = "green_red",
				options = {
					{text = "color_green_red", value = "green_red"},
					{text = "color_orange_red", value = "orange_red"},
					{text = "color_purple_red", value = "purple_red"},
					{text = "color_cyan_red", value = "cyan_red"},
					{text = "color_yellow_red", value = "yellow_red"},
					{text = "color_blue_red", value = "blue_red"},
					{text = "color_white_red", value = "white_red"},
					{text = "color_pink_red", value = "pink_red"},
				}
			},
			{
				setting_id = "special_color_mode",
				type = "dropdown",
				default_value = "cyan_red",
				options = {
					{text = "color_green_red", value = "green_red"},
					{text = "color_orange_red", value = "orange_red"},
					{text = "color_purple_red", value = "purple_red"},
					{text = "color_cyan_red", value = "cyan_red"},
					{text = "color_yellow_red", value = "yellow_red"},
					{text = "color_blue_red", value = "blue_red"},
					{text = "color_white_red", value = "white_red"},
					{text = "color_pink_red", value = "pink_red"},
				}
			},
		}
	}
}
