local mod = get_mod("supersyrum")
local path = "supersyrum/scripts/mods/supersyrum/"
local strings = {
    mod_name = { en = "SuperSyrum" },
    mod_description = { en = "Enemy overlays and configurable combat assists." },
    esp_options = { en = "ESP" },
    enable_esp = { en = "Enable ESP" },
    enable_esp_description = { en = "Show the enemy overlay." },
    esp_style = { en = "ESP Style" },
    esp_style_description = { en = "Emperor Vision uses outline settings. Basic Boxes uses the display options below and works when the optional outline files are absent." },
    esp_emperor_vision = { en = "Emperor Vision" },
    esp_basic_boxes = { en = "Basic Boxes" },
    basic_box_options = { en = "Basic Boxes Display" },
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
