local test_outlines = {}

local function load_supersyrum(legacy, saved, disabled, outline_files)
    local strings, env
    local hooks, player_calls = {}, 0
    local player
    local mod = {
        get = function(_, id) return saved[id] end,
        set = function(self, id, value, notify)
            saved[id] = value
            if notify then self.on_setting_changed(id) end
        end,
        is_enabled = function() return true end,
        localize = function(_, id) return assert(strings[id].en) end,
        io_dofile = function(_, path) return setfenv(assert(loadfile(path .. ".lua")), env)() end,
        original_require = function() return {} end,
        command = function() end,
    }

    local function record_hook(_, class, method, callback)
        hooks[tostring(class) .. "." .. method] = callback
    end
    mod.hook = record_hook
    mod.hook_safe = record_hook

    local visited = {}
    local function apply_defaults(widgets)
        for _, widget in ipairs(widgets) do
            local id = widget.setting_id
            assert(not visited[id], "Duplicate setting: " .. id)
            visited[id] = true
            assert(widget.localize == false and widget.title or strings[id] and strings[id].en,
                "Missing English setting label: " .. id)
            if saved[id] == nil then
                saved[id] = widget.default_value
            end
            if widget.sub_widgets then
                apply_defaults(widget.sub_widgets)
            end
        end
    end

    local registered = false
    env = setmetatable({
        Actor = {}, PhysicsWorld = {}, Quaternion = {}, ScriptUnit = {}, Unit = {}, Vector3 = {}, World = {},
        CLASS = { OutlineSystem = "OutlineSystem" },
        ALIVE = { player = true },
        HEALTH_ALIVE = { existing_enemy = true, new_enemy = true },
        test_outlines = test_outlines,
        Application = { user_setting = function(key)
            if key == "language_id" then return "en" end
            assert(key == "mods_settings")
            return legacy
        end },
        Mods = outline_files and { lua = {
            loadstring = loadstring,
            io = { open = function(path)
                local source = outline_files[path:match("([^/]+)%.lua$")]
                if source then
                    return { read = function() return source end, close = function() end }
                end
            end },
        } },
        Managers = { player = { local_player = function()
            player_calls = player_calls + 1
            return player
        end } },
        require = function() return {} end,
        fassert = assert,
        get_mod = function(id)
            if id == "DMF" then
                return { get = function() return disabled end }
            end
            if id == "emperor_vision" then
                return nil
            end
            assert(id == "supersyrum", id)
            return mod
        end,
        new_mod = function(id, paths)
            assert(not registered and id == "supersyrum")
            registered = true
            strings = mod:io_dofile(paths.mod_localization)
            local data = mod:io_dofile(paths.mod_data)
            assert(data.name == "SuperSyrum" and data.is_togglable)
            local widgets = data.options.widgets
            local pages = { "esp_options", "gambits_options", "gambits_profiles" }
            if outline_files then
                for _, id in ipairs({ "outline_options", "outline_bosses", "outline_elites", "outline_specials", "outline_other" }) do
                    table.insert(pages, id)
                end
            end
            assert(#widgets == #pages)
            for i, id in ipairs(pages) do
                assert(widgets[i].setting_id == id and widgets[i].tab == strings[id].en)
            end
            assert(widgets[1].sub_widgets[1].setting_id == "enable_esp")
            assert(widgets[1].sub_widgets[3].setting_id == "basic_box_options")
            assert(widgets[2].sub_widgets[1].setting_id == "enable_gambits")
            assert(widgets[2].sub_widgets[2].setting_id == "priority_profile")
            assert(widgets[2].sub_widgets[3].setting_id == "gambits_activation")
            assert(#widgets[3].sub_widgets == 8 and widgets[3].sub_widgets[1].setting_id == "priority_targets")
            if outline_files then
                for i, breed in ipairs({ "boss", "elite", "special", "unknown" }) do
                    local widget = widgets[4 + i].sub_widgets[1]
                    assert(widget.setting_id == "emperor_vision_" .. breed .. "_group" and widget.tab == nil)
                end
            end
            apply_defaults(widgets)
            mod:io_dofile(paths.mod_script)
        end,
    }, { __index = _G })
    env._G = env
    setfenv(assert(loadfile("supersyrum/supersyrum.mod")), env)().run()
    assert(registered)
    mod.on_all_mods_loaded()

    return mod, hooks, function() return player_calls end, function(value) player = value end
end

local fresh = {}
local mod, hooks, calls = load_supersyrum({}, fresh, {})
assert(fresh.enable_esp == true and fresh.enable_gambits == true)
assert(mod.toggle_aim and mod.toggle_triggerbot and mod.toggle_boss_lock)
local esp = assert(hooks["HudElementCrosshair.update"])
local gambits = assert(hooks["PlayerUnitFirstPersonExtension.fixed_update"])
esp()
gambits()
assert(calls() == 2)

mod:set("enable_gambits", false)
mod.on_setting_changed("enable_gambits")
esp()
gambits()
assert(calls() == 3)
for _, id in ipairs({ "InputService._get", "InputService._get_simulate" }) do
    local hook = assert(hooks[id])
    assert(hook(function(_, action) return action end, { type = "Ingame" }, "action_one_hold") == "action_one_hold")
end

mod:set("enable_esp", false)
mod:set("enable_gambits", true)
mod.on_setting_changed("enable_gambits")
esp()
assert(calls() == 3)
gambits()
assert(calls() == 4)

local legacy = {
    espenis = { draw_box = false, elite_color_mode = "orange_red" },
    ["darktide-lua-gambits"] = { triggerbot_keybind = {}, veteran_target_hounds = 0, fov_angle = 42 },
}
local disabled = { ["darktide-lua-gambits"] = true }
local upgradable = { fov_angle = 55 }
load_supersyrum(legacy, upgradable, disabled)
assert(upgradable.enable_esp == true and upgradable.enable_gambits == false)
assert(upgradable.draw_box == false and upgradable.elite_color_mode == "orange_red")
assert(#upgradable.triggerbot_keybind == 0 and upgradable.veteran_target_hounds == 0 and upgradable.fov_angle == 55)

upgradable.draw_box = true
upgradable.enable_gambits = true
load_supersyrum(legacy, upgradable, disabled)
assert(upgradable.draw_box == true and upgradable.enable_gambits == true)

local outline_files = {
    emperor_vision_localization = [[return { color = { en = "Outline Color" } }]],
    emperor_vision_config = [[
        return {
            default_color = 120,
            UNKNOWN_BREED_KEY = "unknown",
            get_setting_ids = function(breed) return { group = breed .. "_group" } end,
            get_ordered_breed_entries = function()
                return {
                    { breed_name = "boss", category = "captain" },
                    { breed_name = "elite", category = "far" },
                    { breed_name = "special", category = "disabler" },
                }
            end,
        }
    ]],
    emperor_vision_data = [[
        local mod = get_mod("emperor_vision")
        local config = mod:io_dofile("emperor_vision/scripts/mods/emperor_vision/emperor_vision_config")
        local widgets = {
            { setting_id = "color", title = mod:localize("color"), localize = false,
              type = "numeric", default_value = config.default_color },
        }
        for _, breed in ipairs({ "boss", "elite", "special", "unknown" }) do
            widgets[#widgets + 1] = {
                setting_id = config.get_setting_ids(breed).group,
                tab = breed, title = breed, type = "group", localize = false,
                sub_widgets = {
                    { setting_id = breed .. "_enabled", title = "Enabled", localize = false,
                      type = "checkbox", default_value = true },
                },
            }
        end
        return { options = { widgets = widgets } }
    ]],
    emperor_vision = [[
        local mod = get_mod("emperor_vision")
        mod.on_enabled = function() mod.enabled = true end
        mod.on_disabled = function()
            mod.enabled = false
            for unit in pairs(test_outlines) do
                test_outlines[unit] = nil
            end
        end
        mod:hook_safe(CLASS.OutlineSystem, "on_add_extension", function(_, _, unit, extension_name)
            if mod.enabled and extension_name == "MinionOutlineExtension" then
                test_outlines[unit] = true
            end
        end)
        mod.on_setting_changed = function(id)
            assert(id == "color" and mod:get(id) == 77)
        end
    ]],
}
local outline_settings = {}
local inherited_outline = { emperor_vision = { color = 65, special_enabled = false } }
local integrated, integrated_hooks, integrated_calls, set_player =
    load_supersyrum(inherited_outline, outline_settings, {}, outline_files)
local draw_boxes = integrated_hooks["HudElementCrosshair.update"]
local add_extension = integrated_hooks["OutlineSystem.on_add_extension"]
local outline_system = { _unit_extension_data = {
    existing_enemy = { name = "MinionOutlineExtension" },
    dead_enemy = { name = "MinionOutlineExtension" },
    prop = { name = "PropOutlineExtension" },
} }
assert(outline_settings.esp_style == "emperor_vision" and integrated.outlines_active)
add_extension(outline_system, nil, "existing_enemy", "MinionOutlineExtension")
assert(test_outlines.existing_enemy)
assert(outline_settings.emperor_vision_color == 65, "Emperor Vision settings should migrate")
assert(outline_settings.emperor_vision_special_enabled == false, "Moved outline settings should migrate")
integrated:set("emperor_vision_color", 77, true)
draw_boxes()
assert(integrated_calls() == 0, "Boxes should be hidden when Emperor Vision is drawing")

integrated:set("enable_gambits", false)
integrated.on_setting_changed("enable_gambits")
assert(integrated.outlines_active)
integrated:set("esp_style", "basic_boxes")
integrated.on_setting_changed("esp_style")
assert(not integrated.outlines_active and not outline_settings.enable_gambits)
assert(not test_outlines.existing_enemy)
draw_boxes()
assert(integrated_calls() == 1)

integrated:set("esp_style", "emperor_vision")
integrated.on_setting_changed("esp_style")
assert(integrated.outlines_active)
add_extension(outline_system, nil, "new_enemy", "MinionOutlineExtension")
assert(test_outlines.new_enemy)
local update_outlines = integrated_hooks["OutlineSystem.update"] or function() end
update_outlines(outline_system)
assert(not test_outlines.existing_enemy, "Restoration should wait for the local player")
set_player({ player_unit = "player" })
update_outlines(outline_system)
assert(test_outlines.existing_enemy, "Returning to Emperor Vision should restore already-spawned enemies")
assert(not test_outlines.dead_enemy and not test_outlines.prop)
integrated:set("enable_esp", false)
integrated.on_setting_changed("enable_esp")
assert(not integrated.outlines_active)
update_outlines(outline_system)
assert(next(test_outlines) == nil)
local calls_before_draw = integrated_calls()
draw_boxes()
assert(integrated_calls() == calls_before_draw)

integrated:set("enable_esp", true)
integrated.on_setting_changed("enable_esp")
integrated.on_disabled()
assert(not integrated.outlines_active)
integrated.on_enabled()
assert(integrated.outlines_active)
integrated.toggle_emperor_vision()
assert(not integrated.outlines_active and not outline_settings.enable_esp)
integrated.on_unload()

print("PASS SuperSyrum registration, feature toggles, and settings migration")
print("PASS Emperor Vision activation, Basic Boxes fallback, and independent Gambits toggle")
