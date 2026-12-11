local mod = get_mod("supersyrum")
local path = "supersyrum/scripts/mods/supersyrum/"
local Breeds = require("scripts/settings/breed/breeds")
local BreedSettings = require("scripts/settings/breed/breed_settings")
local esp_data = mod:io_dofile(path .. "esp_data")
local esp = esp_data.options.widgets
local outline_config = esp_data.outlines
local gambits_data = mod:io_dofile(path .. "gambits_data")
local gambits = gambits_data.options.widgets
local profiles = gambits_data.profiles
local settings = Application.user_setting("mods_settings") or {}

local function copy_settings(widgets, saved)
    for _, widget in ipairs(widgets) do
        local id = widget.setting_id
        local value = saved[id]
        if widget.type ~= "group" and mod:get(id) == nil and value ~= nil then
            mod:set(id, value)
        end
        if widget.sub_widgets then
            copy_settings(widget.sub_widgets, saved)
        end
    end
end

-- Import before DMF initializes widget defaults and registers keybinds.
if not mod:get("legacy_settings_imported") then
    local old_esp = settings.espenis
    local old_gambits = settings["darktide-lua-gambits"]
    local disabled = get_mod("DMF"):get("disabled_mods_list") or {}

    if old_esp or old_gambits or disabled.espenis or disabled["darktide-lua-gambits"] then
        copy_settings(esp, old_esp or {})
        copy_settings(gambits, old_gambits or {})
        copy_settings(profiles, old_gambits or {})
        if mod:get("enable_esp") == nil then
            mod:set("enable_esp", old_esp ~= nil and not disabled.espenis)
        end
        if mod:get("enable_gambits") == nil then
            mod:set("enable_gambits", old_gambits ~= nil and not disabled["darktide-lua-gambits"])
        end
    end
    mod:set("legacy_settings_imported", true)
end
gambits_data.migrate_raycast_modes(mod)

local function saved_vision_setting(id)
    local value = mod:get("emperor_vision_" .. id)
    if value == nil then
        value = (settings.emperor_vision or {})[id]
    end
    return value
end

local function import_vision_setting(id, value)
    if value ~= nil and mod:get(id) == nil then
        mod:set(id, value)
    end
end

local function import_vision_number(id, value, minimum, maximum)
    if type(value) == "number" then
        import_vision_setting(id, math.max(minimum, math.min(maximum, value)))
    end
end

local function migrate_enemy(id)
    local legacy = "breed_" .. id .. "_"
    local prefix = "outlines_breed_" .. id .. "_"
    local enabled = saved_vision_setting(legacy .. "enabled")
    local los = saved_vision_setting(legacy .. "los_behavior")
    local visibility = saved_vision_setting(legacy .. "visibility")
    local distance = saved_vision_setting(legacy .. "distance")
    local red = saved_vision_setting(legacy .. "color_r")
    local green = saved_vision_setting(legacy .. "color_g")
    local blue = saved_vision_setting(legacy .. "color_b")
    local has_color = red ~= nil or green ~= nil or blue ~= nil
    if enabled == nil and los ~= "enabled" and los ~= "disabled"
        and visibility == nil and distance == nil and not has_color then
        return
    end
    import_vision_setting(prefix .. "override", true)
    import_vision_setting(prefix .. "enabled", enabled)
    if los == "enabled" or los == "disabled" then
        import_vision_setting(prefix .. "los_behavior", los)
    end
    import_vision_number(prefix .. "visibility", visibility, 0, 100)
    local minimum, maximum = unpack(outline_config.range_limits)
    import_vision_number(prefix .. "distance", distance, minimum, maximum)
    if has_color then
        import_vision_setting(prefix .. "custom_color", true)
        import_vision_number(prefix .. "color_r", red, 0, 255)
        import_vision_number(prefix .. "color_g", green, 0, 255)
        import_vision_number(prefix .. "color_b", blue, 0, 255)
    end
end

local function enemy_title(id, display_name)
    local localization = Managers.localization
    if display_name and localization and localization:exists(display_name) then
        local title = localization:localize(display_name)
        if title and title ~= "" then
            return title
        end
    end
    return (id:gsub("_", " "):gsub("%f[%a]%l", string.upper))
end

local enemy_types = {}
for id, breed in pairs(Breeds) do
    if breed.breed_type == BreedSettings.types.minion then
        local category = outline_config.category_for(breed)
        local color = outline_config.emperor_color_for(category, breed.tags or {})
        enemy_types[#enemy_types + 1] = {
            id = id, title = enemy_title(id, breed.display_name), default_rgb = outline_config.emperor_vision_colors[color],
        }
    end
end
table.sort(enemy_types, function(a, b)
    if a.title == b.title then return a.id < b.id end
    return a.title < b.title
end)

if mod:get("esp_style") == "emperor_vision" then
    local global_override = saved_vision_setting("use_global_outline_override")
    import_vision_setting("outlines_require_line_of_sight", saved_vision_setting("require_line_of_sight"))
    import_vision_setting("outlines_global_override", global_override)
    import_vision_number("outlines_global_visibility", saved_vision_setting("global_outline_visibility"), 0, 100)
    if global_override == true then
        local minimum, maximum = unpack(outline_config.range_limits)
        import_vision_number("outlines_range", saved_vision_setting("global_outline_distance"), minimum, maximum)
    end
    for _, enemy in ipairs(enemy_types) do
        migrate_enemy(enemy.id)
    end
    mod:set("outlines_color_preset", "emperor_vision")
    mod:set("esp_style", "outlines")
end

local function group(id, children)
    return { setting_id = id, type = "group", sub_widgets = children }
end

local function page(id, children)
    local widget = group(id, children)
    widget.tab = mod:localize(id)
    return widget
end

local esp_style = {
    setting_id = "esp_style",
    type = "dropdown",
    default_value = "outlines",
    options = {
        { text = "esp_outlines", value = "outlines", show_widgets = {} },
        { text = "esp_basic_boxes", value = "basic_boxes", show_widgets = { 1 } },
    },
    sub_widgets = { group("basic_box_options", esp) },
}
local outline_settings = {
    { setting_id = "outlines_range", type = "numeric", range = outline_config.range_limits, default_value = outline_config.default_range },
    { setting_id = "outlines_through_cover", type = "checkbox", default_value = false },
    {
        setting_id = "outlines_color_preset",
        type = "dropdown",
        default_value = "custom",
        tooltip = "outlines_color_preset_description",
        options = {
            { text = "outlines_preset_custom", value = "custom" },
            { text = "outlines_preset_emperor_vision", value = "emperor_vision" },
        },
    },
}
for _, category in ipairs(outline_config.categories) do
    local id = "outlines_" .. category.id
    local colors = {}
    -- DMF localizes and mutates each dropdown's option entries.
    for _, color in ipairs(outline_config.palette) do
        table.insert(colors, { text = "outlines_color_" .. color.id, value = color.id })
    end
    table.insert(outline_settings, group(id, {
        { setting_id = id .. "_enabled", type = "checkbox", default_value = category.enabled },
        { setting_id = id .. "_color", type = "dropdown", options = colors, default_value = category.color },
    }))
end

outline_settings[#outline_settings + 1] = {
    setting_id = "outlines_require_line_of_sight", type = "checkbox", default_value = false,
}
outline_settings[#outline_settings + 1] = {
    setting_id = "outlines_global_override", type = "checkbox", default_value = false,
    tooltip = "outlines_global_override_description",
    sub_widgets = {
        { setting_id = "outlines_global_visibility", type = "numeric", range = { 0, 100 }, default_value = 100 },
    },
}

local function enemy_widget(prefix, id, kind, default)
    return {
        setting_id = prefix .. id, type = kind, default_value = default,
        title = mod:localize("outlines_enemy_" .. id), localize = false,
    }
end

local function enemy_number(prefix, id, default, maximum)
    local widget = enemy_widget(prefix, id, "numeric", default)
    widget.range = { 0, maximum }
    return widget
end

local enemy_settings = {}
local title_counts = {}
for _, enemy in ipairs(enemy_types) do
    title_counts[enemy.title] = (title_counts[enemy.title] or 0) + 1
end
for _, enemy in ipairs(enemy_types) do
    local prefix = "outlines_breed_" .. enemy.id .. "_"
    local los = enemy_widget(prefix, "los_behavior", "dropdown", "global")
    los.options = {
        { text = mod:localize("outlines_enemy_los_global"), value = "global" },
        { text = mod:localize("outlines_enemy_los_enabled"), value = "enabled" },
        { text = mod:localize("outlines_enemy_los_disabled"), value = "disabled" },
    }
    local color = enemy_widget(prefix, "custom_color", "checkbox", false)
    color.sub_widgets = {
        enemy_number(prefix, "color_r", enemy.default_rgb[1], 255),
        enemy_number(prefix, "color_g", enemy.default_rgb[2], 255),
        enemy_number(prefix, "color_b", enemy.default_rgb[3], 255),
    }
    local title = enemy.title
    if title_counts[title] > 1 then
        title = title .. " (" .. enemy.id .. ")"
    end
    enemy_settings[#enemy_settings + 1] = {
        setting_id = prefix .. "override", type = "checkbox", default_value = false, localize = false,
        title = mod:localize("outlines_enemy_override", title),
        tooltip = mod:localize("outlines_enemy_override_description"),
        sub_widgets = {
            enemy_widget(prefix, "enabled", "checkbox", true),
            enemy_number(prefix, "distance", 0, outline_config.range_limits[2]),
            enemy_number(prefix, "visibility", 100, 100),
            los,
            color,
        },
    }
end

table.insert(gambits, 1, { setting_id = "enable_gambits", type = "checkbox", default_value = true })

local widgets = {
    page("esp_options", {
        { setting_id = "enable_esp", type = "checkbox", default_value = true },
        esp_style,
    }),
    page("gambits_options", gambits),
    page("gambits_profiles", profiles),
    page("native_outline_options", outline_settings),
}
if #enemy_settings > 0 then
    widgets[#widgets + 1] = page("outline_enemy_options", enemy_settings)
end

return {
    name = mod:localize("mod_name"),
    description = mod:localize("mod_description"),
    is_togglable = true,
    options = { widgets = widgets },
}
