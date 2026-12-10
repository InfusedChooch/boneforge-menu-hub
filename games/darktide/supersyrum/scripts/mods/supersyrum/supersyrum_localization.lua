local mod = get_mod("supersyrum")
local path = "supersyrum/scripts/mods/supersyrum/"
local strings = {
    mod_name = { en = "SuperSyrum" },
    mod_description = { en = "Enemy overlays and configurable combat assists." },
    esp_options = { en = "ESP" },
    enable_esp = { en = "Enable ESP" },
    enable_esp_description = { en = "Show the enemy overlay." },
    esp_style = { en = "ESP Style" },
    esp_style_description = { en = "Choose colored enemy silhouettes or the Basic Boxes display below." },
    esp_outlines = { en = "SuperSyrum Outlines" },
    esp_emperor_vision = { en = "Emperor Vision (local)" },
    esp_basic_boxes = { en = "Basic Boxes" },
    basic_box_options = { en = "Basic Boxes Display" },
    native_outline_options = { en = "Outlines" },
    outlines_range = { en = "Maximum Range (meters)" },
    outlines_through_cover = { en = "Show Through Cover" },
    outlines_color_preset = { en = "Color Preset" },
    outlines_color_preset_description = { en = "Use the custom colors below or Emperor Vision's default enemy colors. Range, enemy filters, and cover settings apply to both." },
    outlines_preset_custom = { en = "Custom" },
    outlines_preset_emperor_vision = { en = "Emperor Vision" },
    outlines_boss = { en = "Bosses and Monstrosities" },
    outlines_boss_enabled = { en = "Outline Bosses and Monstrosities" },
    outlines_boss_color = { en = "Boss Color" },
    outlines_elite = { en = "Elites" },
    outlines_elite_enabled = { en = "Outline Elites" },
    outlines_elite_color = { en = "Elite Color" },
    outlines_special = { en = "Specialists" },
    outlines_special_enabled = { en = "Outline Specialists" },
    outlines_special_color = { en = "Specialist Color" },
    outlines_regular = { en = "Regular Enemies" },
    outlines_regular_enabled = { en = "Outline Regular Enemies" },
    outlines_regular_color = { en = "Regular Enemy Color" },
    outlines_color_violet = { en = "Violet" },
    outlines_color_amber = { en = "Amber" },
    outlines_color_cyan = { en = "Cyan" },
    outlines_color_white = { en = "White" },
    outlines_color_red = { en = "Red" },
    outlines_color_lime = { en = "Lime" },
    outline_options = { en = "Emperor Vision" },
    outline_bosses = { en = "Boss Outlines" },
    outline_elites = { en = "Elite Outlines" },
    outline_specials = { en = "Special Outlines" },
    outline_other = { en = "Other Outlines" },
    gambits_options = { en = "Gambits" },
    gambits_activation = { en = "Activation Keys" },
    gambits_profiles = { en = "Target Profiles" },
    enable_gambits = { en = "Enable Gambits" },
    enable_gambits_description = { en = "Enable targeting, firing, and guard assists." },
}

for _, source in ipairs({ "esp_localization", "gambits_localization" }) do
    for key, value in pairs(mod:io_dofile(path .. source)) do
        assert(strings[key] == nil, "Duplicate SuperSyrum localization key: " .. key)
        strings[key] = value
    end
end

return strings
