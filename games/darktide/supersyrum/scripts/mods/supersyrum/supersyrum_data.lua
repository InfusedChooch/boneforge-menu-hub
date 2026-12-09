local mod = get_mod("supersyrum")
local path = "supersyrum/scripts/mods/supersyrum/"
local esp = mod:io_dofile(path .. "esp_data").options.widgets
local gambits = mod:io_dofile(path .. "gambits_data").options.widgets
local integration = mod:io_dofile(path .. "emperor_vision")
local outline_widgets = integration and integration.load_widgets()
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
        if mod:get("enable_esp") == nil then
            mod:set("enable_esp", old_esp ~= nil and not disabled.espenis)
        end
        if mod:get("enable_gambits") == nil then
            mod:set("enable_gambits", old_gambits ~= nil and not disabled["darktide-lua-gambits"])
        end
    end
    mod:set("legacy_settings_imported", true)
end

if outline_widgets and not mod:get("emperor_vision_settings_imported") then
    copy_settings(outline_widgets, settings.emperor_vision or {}, #integration.settings_prefix)
    mod:set("emperor_vision_settings_imported", true)
end

table.insert(esp, 1, { setting_id = "enable_esp", type = "checkbox", default_value = true })
table.insert(esp, 2, {
    setting_id = "esp_style",
    type = "dropdown",
    default_value = "emperor_vision",
    options = {
        { text = "esp_emperor_vision", value = "emperor_vision" },
        { text = "esp_basic_boxes", value = "basic_boxes" },
    },
})
table.insert(gambits, 1, { setting_id = "enable_gambits", type = "checkbox", default_value = true })

local widgets = {
    { setting_id = "esp_options", type = "group", sub_widgets = esp },
    { setting_id = "gambits_options", type = "group", sub_widgets = gambits },
}
if outline_widgets then
    widgets[3] = { setting_id = "outline_options", type = "group", sub_widgets = outline_widgets }
end

return {
    name = mod:localize("mod_name"),
    description = mod:localize("mod_description"),
    is_togglable = true,
    options = { widgets = widgets },
}
