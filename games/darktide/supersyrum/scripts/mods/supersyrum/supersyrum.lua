local mod = get_mod("supersyrum")
local path = "supersyrum/scripts/mods/supersyrum/"

mod:io_dofile(path .. "esp")
mod:io_dofile(path .. "gambits")
local native_outlines = mod:io_dofile(path .. "outlines")
mod.update = native_outlines.update

local gambits_changed = mod.on_setting_changed
local gambits_reset = mod.on_settings_reset
local gambits_disabled = mod.on_disabled

local integration, renderer
local function sync_outline(mod_enabled)
    local style = mod_enabled and mod:get("enable_esp") and mod:get("esp_style")
    local use_external = renderer ~= nil and style == "emperor_vision"
    local use_native = style == "outlines" or (style == "emperor_vision" and not renderer)

    if renderer and renderer.enabled and not use_external then
        renderer.on_disabled()
    end
    native_outlines.set_enabled(use_native)
    if use_external and not renderer.enabled then
        renderer.on_enabled()
    end
    mod.outlines_active = use_native or use_external
end

mod.on_all_mods_loaded = function()
    integration = mod:io_dofile(path .. "emperor_vision")
    if integration then
        renderer = integration.load_renderer()
    end
    sync_outline(mod:is_enabled())
end

mod.on_enabled = function()
    sync_outline(true)
end

mod.on_disabled = function()
    gambits_disabled()
    sync_outline(false)
end

mod.on_setting_changed = function(id)
    if id == "enable_esp" or id == "esp_style" then
        sync_outline(mod:is_enabled())
    elseif renderer and id and id:sub(1, #integration.settings_prefix) == integration.settings_prefix then
        if renderer.enabled then
            renderer.on_setting_changed(id:sub(#integration.settings_prefix + 1))
        end
    elseif id and id:sub(1, 9) == "outlines_" then
        native_outlines.refresh()
    else
        gambits_changed(id)
    end
end

mod.on_settings_reset = function()
    gambits_reset()
    sync_outline(false)
    sync_outline(mod:is_enabled())
end

mod.on_unload = function()
    sync_outline(false)
end

mod.toggle_emperor_vision = function()
    if mod:is_enabled() and renderer and mod:get("esp_style") == "emperor_vision" then
        mod:set("enable_esp", not mod:get("enable_esp"), true)
    end
end
