local mod = get_mod("supersyrum")
local path = "supersyrum/scripts/mods/supersyrum/"

mod:io_dofile(path .. "esp")
mod:io_dofile(path .. "gambits")

local gambits_changed = mod.on_setting_changed
local gambits_reset = mod.on_settings_reset
local gambits_disabled = mod.on_disabled

local integration, renderer
local function sync_outline(mod_enabled)
    if not renderer then
        return
    end
    local show = mod_enabled and mod:get("enable_esp") == true and mod:get("esp_style") == "emperor_vision"
    if show ~= renderer.enabled then
        if show then
            renderer.on_enabled()
        else
            renderer.on_disabled()
        end
    end
    mod.outlines_active = renderer.enabled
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
