local mod = get_mod("supersyrum")
local path = "supersyrum/scripts/mods/supersyrum/"

mod:io_dofile(path .. "esp")
mod:io_dofile(path .. "gambits")
local native_outlines = mod:io_dofile(path .. "outlines")
mod.update = native_outlines.update

local gambits_changed = mod.on_setting_changed
local gambits_reset = mod.on_settings_reset
local gambits_disabled = mod.on_disabled

local function sync_outline(mod_enabled)
    local style = mod_enabled and mod:get("enable_esp") and mod:get("esp_style")
    local use_native = style == "outlines"
    native_outlines.set_enabled(use_native)
    mod.outlines_active = use_native
end

mod.on_all_mods_loaded = function()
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
