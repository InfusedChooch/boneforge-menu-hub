local test_outlines = {}
local bundled_dir = "supersyrum/vendor/emperor_vision/"
local standalone_dir = "emperor_vision/scripts/mods/emperor_vision/"

local function load_supersyrum(legacy, saved, disabled, outline_sources, expected_directory)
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
        info = function(self, _, directory) self.outline_directory = directory end,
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
        Mods = { lua = {
            loadstring = loadstring,
            io = { open = function(path)
                local directory, name = path:match("^%.%./mods/(.*/)([^/]+)%.lua$")
                local files = outline_sources and outline_sources[directory]
                local source = files and files[name]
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
            local pages = { "esp_options", "gambits_options", "gambits_profiles", "native_outline_options" }
            if expected_directory then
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
            local styles = widgets[1].sub_widgets[2].options
            assert(#styles == (expected_directory and 3 or 2) and styles[1].value == "outlines")
            assert(widgets[4].sub_widgets[1].setting_id == "outlines_range")
            local preset = widgets[4].sub_widgets[3]
            assert(preset.setting_id == "outlines_color_preset", "Outlines must offer the preset without local files")
            assert(preset.default_value == "custom" and preset.options[2].value == "emperor_vision")
            local color_options = {}
            for i = 4, #widgets[4].sub_widgets do
                local options = widgets[4].sub_widgets[i].sub_widgets[2].options
                assert(not color_options[options[1]], "Outline dropdowns must have independent option entries")
                color_options[options[1]] = true
                for _, option in ipairs(options) do assert(strings[option.text].en) end
            end
            assert(widgets[2].sub_widgets[1].setting_id == "enable_gambits")
            assert(widgets[2].sub_widgets[2].setting_id == "priority_profile")
            assert(widgets[2].sub_widgets[3].setting_id == "gambits_activation")
            assert(#widgets[3].sub_widgets == 8 and widgets[3].sub_widgets[1].setting_id == "priority_targets")
            if expected_directory then
                for i, breed in ipairs({ "boss", "elite", "special", "unknown" }) do
                    local widget = widgets[5 + i].sub_widgets[1]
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
    assert(mod.outline_directory == expected_directory, "Emperor Vision should load from the expected directory")

    return mod, hooks, function() return player_calls end, function(value) player = value end, env
end

local fresh = {}
local mod, hooks, calls = load_supersyrum({}, fresh, {})
assert(fresh.enable_esp == true and fresh.enable_gambits == true)
assert(fresh.esp_style == "outlines" and mod.outlines_active)
mod:set("esp_style", "basic_boxes", true)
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
local outline_settings = { esp_style = "emperor_vision" }
local inherited_outline = { emperor_vision = { color = 65, special_enabled = false } }
local integrated, integrated_hooks, integrated_calls, set_player =
    load_supersyrum(inherited_outline, outline_settings, {}, { [bundled_dir] = outline_files }, bundled_dir)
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

local standalone = { [standalone_dir] = outline_files }
assert(load_supersyrum({}, { esp_style = "emperor_vision" }, {}, standalone, standalone_dir).outlines_active)

local incomplete = { emperor_vision = [[error("Incomplete renderer must never be executed")]] }
local migrated = { esp_style = "emperor_vision" }
assert(load_supersyrum({}, migrated, {}, { [bundled_dir] = incomplete }).outlines_active)
assert(migrated.esp_style == "outlines")
standalone[bundled_dir] = incomplete
assert(load_supersyrum({}, {}, {}, standalone, standalone_dir).outlines_active)
standalone[bundled_dir] = outline_files
assert(load_supersyrum({}, {}, {}, standalone, bundled_dir).outlines_active)

local native, _, _, set_local_player, game = load_supersyrum({}, {}, {})
game.Managers.player.local_player_safe = function()
    error("The new renderer must wait for world systems before looking up the local player")
end
native.update(0.2)
game.Managers.player.local_player_safe = game.Managers.player.local_player
local friendly_side, enemy_side = {}, {}
friendly_side.enemy_sides_lookup = { [enemy_side] = true }
local sides = { player = friendly_side }
local outline_templates = {}
local units, positions, breeds = {}, { player = 0 }, {}
local stock_ping = "smart_tagged_enemy"
local adds = 0
local system = {
    _unit_extension_data = units,
    has_outline = function(_, unit, slot)
        for _, name in ipairs(units[unit].outlines) do
            if name == slot then return true end
        end
        return false
    end,
    add_outline = function(self, unit, slot)
        assert(not self:has_outline(unit, slot), "Duplicate outline stack")
        assert(outline_templates[slot].priority > 4)
        table.insert(units[unit].outlines, slot)
        adds = adds + 1
    end,
    remove_outline = function(_, unit, slot)
        assert(slot ~= stock_ping, "SuperSyrum must preserve the game's pings")
        local outlines = units[unit].outlines
        for index, name in ipairs(outlines) do
            if name == slot then
                table.remove(outlines, index)
                return
            end
        end
    end,
}
local function minion(unit, side, position, tags)
    sides[unit], positions[unit], breeds[unit] = side, position, { tags = tags }
    game.HEALTH_ALIVE[unit] = true
    units[unit] = { name = "MinionOutlineExtension", outlines = {}, settings = outline_templates }
end
minion("elite", enemy_side, 8, { elite = true })
minion("far_elite", enemy_side, 90, { elite = true })
minion("ally", friendly_side, 7, { elite = true })
minion("regular", enemy_side, 6, {})
minion("specialist", enemy_side, 5, { special = true })
units.specialist.outlines[1] = stock_ping
game.Managers.state = { extension = { system = function(_, name)
    if name == "outline_system" then return system end
    if name == "side_system" then return { side_by_unit = sides } end
end } }
game.Unit.world_position = function(unit) return positions[unit] end
game.Vector3.length_squared = function(vector) return vector * vector end
game.ScriptUnit.has_extension = function(unit) return { breed = function() return breeds[unit] end } end
set_local_player({ player_unit = "player" })

local amber = "supersyrum_outline_amber"
native.update(0.2)
assert(system:has_outline("elite", amber) and adds == 1, "Only the living nearby hostile elite should be outlined")
assert(system:has_outline("specialist", stock_ping))
native.update(0.2)
assert(adds == 1)

native:set("esp_style", "basic_boxes", true)
assert(not system:has_outline("elite", amber))
native:set("esp_style", "outlines", true)
native.update(0.01)
assert(system:has_outline("elite", amber), "Switching back should outline enemies already present")

native:set("outlines_elite_color", "red", true)
native:set("outlines_through_cover", true, true)
native.update(0.01)
local red_cover = "supersyrum_outline_red_cover"
assert(system:has_outline("elite", red_cover) and not system:has_outline("elite", amber))
assert(outline_templates[red_cover].material_layers[2] == "minion_outline_reversed_depth")

minion("gunner", enemy_side, 6, { elite = true, far = true })
minion("shotgunner", enemy_side, 6, { elite = true, close = true })
minion("sniper", enemy_side, 6, { special = true, sniper = true })
minion("hound", enemy_side, 6, { special = true, disabler = true })
minion("daemonhost", enemy_side, 6, { witch = true, monster = true })
breeds.daemonhost.is_boss = true
minion("ritualist", enemy_side, 6, { ritualist = true })
native:set("outlines_color_preset", "emperor_vision", true)
native.update(0.01)
local function expect_rgb(unit, red, green, blue)
    local outline = outline_templates[units[unit].outlines[1]]
    assert(outline and outline.color[1] == red / 255 and outline.color[2] == green / 255
        and outline.color[3] == blue / 255, unit .. " should use its Emperor Vision color")
    assert(outline.material_layers[2] == "minion_outline_reversed_depth")
end
expect_rgb("elite", 0, 120, 255)
expect_rgb("gunner", 0, 255, 120)
expect_rgb("shotgunner", 0, 255, 120)
expect_rgb("sniper", 255, 0, 0)
expect_rgb("hound", 255, 255, 0)
expect_rgb("daemonhost", 255, 0, 180)
expect_rgb("ritualist", 200, 200, 200)
assert(#units.regular.outlines == 0 and #units.far_elite.outlines == 0)
assert(system:has_outline("specialist", stock_ping))
native:set("outlines_color_preset", "custom", true)
native.update(0.01)
assert(system:has_outline("elite", red_cover), "Returning to Custom must restore existing colors")

game.HEALTH_ALIVE.elite = false
assert(not outline_templates[red_cover].visibility_check("elite"))
native.update(0.2)
assert(not system:has_outline("elite", red_cover))

native:set("outlines_regular_enabled", true, true)
native.update(0.01)
assert(system:has_outline("regular", "supersyrum_outline_white_cover"))
native:set("enable_esp", false, true)
assert(#units.regular.outlines == 0 and system:has_outline("specialist", stock_ping))
assert(native:get("enable_gambits"))

print("PASS SuperSyrum registration, feature toggles, and settings migration")
print("PASS Emperor Vision activation, Basic Boxes switching, and independent Gambits toggle")
print("PASS embedded Emperor Vision, standalone compatibility, and incomplete-copy fallback")
print("PASS native outlines and Emperor Vision colors without external files, including filters, switches, and stock pings")
