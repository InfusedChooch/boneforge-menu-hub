local mod = get_mod("supersyrum")
local path = "supersyrum/scripts/mods/supersyrum/"
local esp = mod:io_dofile(path .. "esp_data").options.widgets
local outline_config = mod:io_dofile(path .. "outlines_config")
local gambits_data = mod:io_dofile(path .. "gambits_data")
local gambits = gambits_data.options.widgets
local profiles = gambits_data.profiles
local integration = mod:io_dofile(path .. "emperor_vision")
local outline_widgets, outline_pages
if integration then
    outline_widgets, outline_pages = integration.load_widgets()
end
local settings = Application.user_setting("mods_settings") or {}

local function copy_settings(widgets, saved, prefix_length)
    for _, widget in ipairs(widgets) do
        local id = widget.setting_id
        local value = saved[id:sub((prefix_length or 0) + 1)]
        if widget.type ~= "group" and mod:get(id) == nil and value ~= nil then
            mod:set(id, value)
        end
        if widget.sub_widgets then
            copy_settings(widget.sub_widgets, saved, prefix_length)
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

if outline_widgets and not mod:get("emperor_vision_settings_imported") then
    copy_settings(outline_widgets, settings.emperor_vision or {}, #integration.settings_prefix)
    mod:set("emperor_vision_settings_imported", true)
end
if not outline_widgets and mod:get("esp_style") == "emperor_vision" then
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
        { text = "esp_outlines", value = "outlines" },
        { text = "esp_basic_boxes", value = "basic_boxes" },
    },
}
if outline_widgets then
    table.insert(esp_style.options, { text = "esp_emperor_vision", value = "emperor_vision" })
end

local outline_settings = {
    { setting_id = "outlines_range", type = "numeric", range = { 5, 120 }, default_value = outline_config.default_range },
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

table.insert(gambits, 1, { setting_id = "enable_gambits", type = "checkbox", default_value = true })

local widgets = {
    page("esp_options", {
        { setting_id = "enable_esp", type = "checkbox", default_value = true },
        esp_style,
        group("basic_box_options", esp),
    }),
    page("gambits_options", gambits),
    page("gambits_profiles", profiles),
    page("native_outline_options", outline_settings),
}

if outline_widgets then
    local sections = {}
    for _, widget in ipairs(outline_widgets) do
        local id = outline_pages[widget.setting_id] or "outline_options"
        sections[id] = sections[id] or {}
        table.insert(sections[id], widget)
    end

    for _, id in ipairs({ "outline_options", "outline_bosses", "outline_elites", "outline_specials", "outline_other" }) do
        if sections[id] then
            table.insert(widgets, page(id, sections[id]))
        end
    end
end

return {
    name = mod:localize("mod_name"),
    description = mod:localize("mod_description"),
    is_togglable = true,
    options = { widgets = widgets },
}
