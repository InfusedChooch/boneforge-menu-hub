local enemy_breed_path = "scripts/settings/breed/breeds"
local breed_settings_path = "scripts/settings/breed/breed_settings"
local test_breeds = {
    renegade_sniper = {
        breed_type = "minion", tags = { special = true, sniper = true },
        display_name = "loc_breed_display_name_renegade_sniper",
    },
    chaos_poxwalker = { breed_type = "minion", tags = { horde = true } },
    attack_valkyrie = { breed_type = "minion", display_name = "loc_breed_display_name_attack_valkyrie" },
    human = { breed_type = "player" },
}

local function load_supersyrum(legacy, saved, disabled, game_api)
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
        localize = function(_, id, ...) return string.format(assert(strings[id].en), ...) end,
        io_dofile = function(_, path)
            if game_api and game_api.fail_gambits and path == "supersyrum/scripts/mods/supersyrum/gambits" then
                return false
            end
            return setfenv(assert(loadfile(path .. ".lua")), env)()
        end,
        original_require = function(_, path) return game_api and game_api.modules[path] or {} end,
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
            if widget.localize ~= false then
                mod:localize(widget.title or id)
                local tooltip = widget.tooltip or id .. "_description"
                if widget.tooltip or strings[tooltip] then
                    mod:localize(tooltip)
                end
            else
                assert(widget.title, "Missing setting label: " .. id)
            end
            local options = widget.options
            if options and (options.localize == true or (options.localize == nil and widget.localize ~= false)) then
                for _, option in ipairs(options) do mod:localize(option.text) end
            end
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
        Application = { user_setting = function(key)
            if key == "language_id" then return "en" end
            assert(key == "mods_settings")
            return legacy
        end },
        Managers = {
            player = { local_player = function()
                player_calls = player_calls + 1
                return player
            end },
            localization = {
                exists = function(_, key) return key == "loc_breed_display_name_renegade_sniper" end,
                localize = function(_, key)
                    assert(key == "loc_breed_display_name_renegade_sniper", "Do not localize a missing breed key")
                    return "Scab Sniper"
                end,
            },
        },
        require = function(path)
            if path == enemy_breed_path then return test_breeds end
            if path == breed_settings_path then return { types = { minion = "minion" } } end
            return game_api and game_api.modules[path] or {}
        end,
        fassert = assert,
        get_mod = function(id)
            if id == "DMF" then
                return { get = function() return disabled end }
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
            local pages = { "esp_options", "gambits_options", "gambits_profiles", "native_outline_options", "outline_enemy_options" }
            assert(#widgets == #pages)
            for i, id in ipairs(pages) do
                assert(widgets[i].setting_id == id and widgets[i].tab == strings[id].en)
            end
            assert(widgets[1].sub_widgets[1].setting_id == "enable_esp")
            local style_picker = widgets[1].sub_widgets[2]
            assert(#widgets[1].sub_widgets == 2 and style_picker.sub_widgets[1].setting_id == "basic_box_options")
            local styles = style_picker.options
            assert(#styles == 2 and styles[1].value == "outlines" and styles[2].value == "basic_boxes")
            assert(#styles[1].show_widgets == 0 and styles[2].show_widgets[1] == 1,
                "Only Basic Boxes should show its display controls")
            assert(widgets[4].sub_widgets[1].setting_id == "outlines_range")
            local preset = widgets[4].sub_widgets[3]
            assert(preset.setting_id == "outlines_color_preset", "Outlines must offer the preset without local files")
            assert(preset.default_value == "custom" and preset.options[2].value == "emperor_vision")
            local color_options = {}
            for i = 4, 7 do
                local options = widgets[4].sub_widgets[i].sub_widgets[2].options
                assert(not color_options[options[1]], "Outline dropdowns must have independent option entries")
                color_options[options[1]] = true
                for _, option in ipairs(options) do assert(strings[option.text].en) end
            end
            local enemies = widgets[5].sub_widgets
            assert(#enemies == 3 and enemies[1].setting_id == "outlines_breed_attack_valkyrie_override")
            assert(enemies[1].title == "Override Attack Valkyrie", "Use a readable name when the game key is missing")
            assert(enemies[2].setting_id == "outlines_breed_chaos_poxwalker_override")
            assert(enemies[3].setting_id == "outlines_breed_renegade_sniper_override")
            assert(enemies[3].title == "Override Scab Sniper", "Keep localized enemy names when available")
            assert(enemies[3].sub_widgets[3].title == "Visibility (%)")
            assert(mod:localize("outlines_global_visibility") == "Global Visibility (%)")
            assert(enemies[3].sub_widgets[4].options[2].value == "enabled")
            assert(widgets[2].sub_widgets[1].setting_id == "enable_gambits")
            assert(widgets[2].sub_widgets[2].setting_id == "priority_profile")
            assert(widgets[2].sub_widgets[3].setting_id == "gambits_activation")
            assert(#widgets[3].sub_widgets == 9 and widgets[3].sub_widgets[1].setting_id == "priority_targets")
            assert(widgets[3].sub_widgets[9].setting_id == "dauntless_profile_targets")
            for _, profile in ipairs(widgets[3].sub_widgets) do
                local raycast = profile.sub_widgets[1]
                assert(raycast.setting_id:match("triggerbot_use_raycast$"))
                assert(#raycast.options == 3, "Every profile should offer three distinct raycast modes")
                for i, mode in ipairs({ "off", "on", "on_with_spread" }) do
                    assert(raycast.options[i].value == mode and strings[raycast.options[i].text].en)
                end
            end
            apply_defaults(widgets)
            assert(not visited.enable_quick_aim, "The WIP option must stay out of Mod Options")
            mod:io_dofile(paths.mod_script)
        end,
    }, { __index = _G })
    if game_api then
        for name, value in pairs(game_api.globals) do env[name] = value end
    end
    env._G = env
    setfenv(assert(loadfile("supersyrum/supersyrum.mod")), env)().run()
    assert(registered)
    mod.on_all_mods_loaded()

    return mod, hooks, function() return player_calls end, function(value) player = value end, env
end

local fresh = {}
local mod, hooks, calls = load_supersyrum({}, fresh, {})
assert(fresh.enable_esp == true and fresh.enable_gambits == true)
assert(fresh.esp_style == "outlines" and mod.outlines_active)
assert(not hooks["PlayerUnitInputExtension.get_orientation"], "The WIP orientation override must stay disabled")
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

local failed_gambits, visual_hooks, visual_calls = load_supersyrum({}, {}, {}, {
    fail_gambits = true, modules = {}, globals = {},
})
assert(failed_gambits.outlines_active)
failed_gambits:set("esp_style", "basic_boxes", true)
visual_hooks["HudElementCrosshair.update"]()
assert(visual_calls() == 1, "Basic Boxes must still run when Gambits fails to load")
failed_gambits.toggle_aim(true)
failed_gambits.toggle_boss_lock(true)
failed_gambits.toggle_triggerbot(true)
failed_gambits:set("enable_gambits", false, true)
failed_gambits.on_settings_reset()
failed_gambits:set("esp_style", "outlines", true)
assert(failed_gambits.outlines_active)
failed_gambits.on_disabled()
assert(not failed_gambits.outlines_active)
print("PASS Basic Boxes, Outlines, and menu callbacks after a Gambits load failure")

local legacy = {
    espenis = { draw_box = false, elite_color_mode = "orange_red" },
    ["darktide-lua-gambits"] = {
        triggerbot_keybind = {}, veteran_target_hounds = 0, fov_angle = 42,
        triggerbot_use_raycast = "on_with_targeting", veteran_triggerbot_use_raycast = "on_with_recoil",
    },
}
local disabled = { ["darktide-lua-gambits"] = true }
local upgradable = { fov_angle = 55, zealot_triggerbot_use_raycast = "on_with_recoil_and_spread" }
load_supersyrum(legacy, upgradable, disabled)
assert(upgradable.enable_esp == true and upgradable.enable_gambits == false)
assert(upgradable.draw_box == false and upgradable.elite_color_mode == "orange_red")
assert(#upgradable.triggerbot_keybind == 0 and upgradable.veteran_target_hounds == 0 and upgradable.fov_angle == 55)
assert(upgradable.triggerbot_use_raycast == "on" and upgradable.veteran_triggerbot_use_raycast == "on")
assert(upgradable.zealot_triggerbot_use_raycast == "on_with_spread")

upgradable.draw_box = true
upgradable.enable_gambits = true
load_supersyrum(legacy, upgradable, disabled)
assert(upgradable.draw_box == true and upgradable.enable_gambits == true)

local legacy_vision = {
    emperor_vision = {
        use_global_outline_override = true, global_outline_distance = 80, global_outline_visibility = 60,
        require_line_of_sight = true, breed_renegade_sniper_enabled = false,
        breed_renegade_sniper_distance = 32, breed_renegade_sniper_visibility = 75,
        breed_renegade_sniper_los_behavior = "disabled",
        breed_renegade_sniper_color_r = 90, breed_renegade_sniper_color_g = 170, breed_renegade_sniper_color_b = 250,
    },
}
local sniper_prefix = "outlines_breed_renegade_sniper_"
local migrated = {
    esp_style = "emperor_vision", enable_esp = false, draw_box = false, outlines_range = 54,
    outlines_through_cover = true, outlines_elite_color = "red", outlines_special_enabled = false,
}
local migrated_mod = load_supersyrum(legacy_vision, migrated, {})
assert(migrated.esp_style == "outlines" and migrated.outlines_color_preset == "emperor_vision")
assert(not migrated_mod.outlines_active and migrated.enable_esp == false and migrated.draw_box == false)
assert(migrated.outlines_range == 54 and migrated.outlines_through_cover == true)
assert(migrated.outlines_elite_color == "red" and migrated.outlines_special_enabled == false)
migrated_mod:set("enable_esp", true, true)
assert(migrated_mod.outlines_active)
migrated_mod:set("esp_style", "basic_boxes", true)
assert(not migrated_mod.outlines_active and migrated.outlines_color_preset == "emperor_vision")
migrated_mod:set("outlines_color_preset", "custom", true)
load_supersyrum(legacy_vision, migrated, {})
assert(migrated.esp_style == "basic_boxes" and migrated.outlines_color_preset == "custom")
assert(migrated.draw_box == false and migrated.outlines_elite_color == "red")

local original_range = { esp_style = "emperor_vision" }
assert(load_supersyrum(legacy_vision, original_range, {}).outlines_active)
assert(original_range.outlines_range == 80 and original_range.outlines_color_preset == "emperor_vision")
assert(original_range.outlines_global_override and original_range.outlines_global_visibility == 60)
assert(original_range.outlines_require_line_of_sight and original_range[sniper_prefix .. "override"])
assert(original_range[sniper_prefix .. "enabled"] == false and original_range[sniper_prefix .. "los_behavior"] == "disabled")
assert(original_range[sniper_prefix .. "visibility"] == 75 and original_range[sniper_prefix .. "distance"] == 32)
assert(original_range[sniper_prefix .. "custom_color"] and original_range[sniper_prefix .. "color_r"] == 90)
assert(original_range[sniper_prefix .. "color_g"] == 170 and original_range[sniper_prefix .. "color_b"] == 250)
assert(original_range.outlines_breed_chaos_poxwalker_override == false)

local adapter_range = {
    esp_style = "emperor_vision", emperor_vision_use_global_outline_override = true,
    emperor_vision_global_outline_distance = 150, emperor_vision_breed_renegade_sniper_enabled = true,
    outlines_breed_renegade_sniper_distance = 20,
}
load_supersyrum(legacy_vision, adapter_range, {})
assert(adapter_range.outlines_range == 120, "Imported ranges must respect the native limit")
assert(adapter_range[sniper_prefix .. "enabled"] == true, "Embedded settings should override standalone settings")
assert(adapter_range[sniper_prefix .. "distance"] == 20, "The import must preserve existing native overrides")

local disabled_override = { esp_style = "emperor_vision", emperor_vision_use_global_outline_override = false }
load_supersyrum(legacy_vision, disabled_override, {})
assert(disabled_override.outlines_range == 45, "An explicit disabled override takes precedence")

local style_only = { esp_style = "emperor_vision" }
assert(load_supersyrum({}, style_only, {}).outlines_active)
assert(style_only.esp_style == "outlines" and style_only.outlines_color_preset == "emperor_vision")

local partial_color = { esp_style = "emperor_vision", emperor_vision_breed_renegade_sniper_color_g = 33 }
load_supersyrum({}, partial_color, {})
assert(partial_color[sniper_prefix .. "custom_color"])
assert(partial_color[sniper_prefix .. "color_r"] == 255 and partial_color[sniper_prefix .. "color_g"] == 33
    and partial_color[sniper_prefix .. "color_b"] == 0, "Missing color channels should use the breed preset")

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
breeds.sniper.name = "renegade_sniper"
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

native:set("enable_esp", true, true)
native:set("outlines_color_preset", "emperor_vision", true)
native:set("outlines_special_enabled", false, true)
native:set(sniper_prefix .. "override", true, true)
native:set(sniper_prefix .. "distance", 5, true)
native.update(0.01)
assert(#units.sniper.outlines == 0, "Per-enemy range must exclude a distant enemy")
native:set(sniper_prefix .. "distance", 12, true)
native:set(sniper_prefix .. "custom_color", true, true)
native:set(sniper_prefix .. "color_r", 140, true)
native:set(sniper_prefix .. "color_g", 80, true)
native:set(sniper_prefix .. "color_b", 40, true)
native:set(sniper_prefix .. "visibility", 50, true)
native.update(0.01)
expect_rgb("sniper", 70, 40, 20)
assert(#units.hound.outlines == 0, "The override must leave other enemies in the category alone")
native:set(sniper_prefix .. "color_r", 60, true)
native.update(0.01)
expect_rgb("sniper", 30, 40, 20)
native:set("outlines_global_override", true, true)
native:set("outlines_global_visibility", 25, true)
native:set(sniper_prefix .. "distance", 5, true)
native.update(0.01)
expect_rgb("sniper", 15, 20, 10)

system._physics_world = {}
setmetatable(game.Vector3, { __call = function() return 0 end })
game.Vector3.length = math.abs
local blocked = true
game.PhysicsWorld.raycast = function(world, origin, direction, distance, mode)
    assert(world == system._physics_world and origin == 0 and direction == 1 and distance > 0 and mode == "any")
    return blocked
end
native:set(sniper_prefix .. "los_behavior", "enabled", true)
native.update(0.01)
assert(#units.sniper.outlines == 0, "A blocked line of sight must remove the outline")
blocked = false
native.update(0.2)
expect_rgb("sniper", 15, 20, 10)
native:set("outlines_require_line_of_sight", true, true)
native:set(sniper_prefix .. "los_behavior", "disabled", true)
blocked = true
native.update(0.01)
expect_rgb("sniper", 15, 20, 10)
native:set(sniper_prefix .. "enabled", false, true)
native.update(0.01)
assert(#units.sniper.outlines == 0 and system:has_outline("specialist", stock_ping))
print("PASS per-enemy outline overrides, line of sight, visibility, and preset colors")

do
    local vector_mt = {}
    local function vec(x, y, z) return setmetatable({ x = x, y = y, z = z }, vector_mt) end
    vector_mt.__add = function(a, b) return vec(a.x + b.x, a.y + b.y, a.z + b.z) end
    vector_mt.__sub = function(a, b) return vec(a.x - b.x, a.y - b.y, a.z - b.z) end
    vector_mt.__mul = function(a, scale) return vec(a.x * scale, a.y * scale, a.z * scale) end
    local function dot(a, b) return a.x * b.x + a.y * b.y + a.z * b.z end
    local function length(a) return math.sqrt(dot(a, a)) end
    local vector3 = setmetatable({
        dot = dot,
        length = length,
        normalize = function(a) local n = length(a) return vec(a.x / n, a.y / n, a.z / n) end,
        to_elements = function(a) return a.x, a.y, a.z end,
    }, { __call = function(_, ...) return vec(...) end })

    local entities = { first = true, second = true }
    local positions = { player = vec(0, 0, 0), first = vec(-25, 40, 0), second = vec(-4.5, 99, 0) }
    local health = { first = 100, second = 100 }
    local breed = {
        name = "renegade_sniper", display_name = "sniper", tags = { special = true },
        hit_zone_weakspot_types = { head = "weakspot" },
    }
    local unit_data = { breed = function() return breed end }
    local components = {
        inventory = { wielded_slot = "slot_secondary" },
        first_person = { position = vec(0, 0, 1), rotation = vec(0, 1, 0) },
        recoil = { yaw_offset = 0, pitch_offset = 0 },
        sway = { offset_x = 0, offset_y = 0 },
    }
    local function extension(unit, system)
        if system == "unit_data_system" then
            if unit == "player" then
                return { read_component = function(_, name) return components[name] end }
            end
            return unit_data
        elseif system == "health_system" and health[unit] then
            return {
                is_alive = function() return health[unit] > 0 end,
                current_health = function() return health[unit] end,
                max_health = function() return 100 end,
            }
        end
    end

    local rects, labels, triangles, localized = {}, {}, {}, 0
    local aim_updates, teammate_alive, aim_held = 0, true, true
    local teammate = { peer_id = function() return "peer" end, unit_is_alive = function() return teammate_alive end }
    local player = {
        player_unit = "player",
        unit_is_alive = function() return true end,
        set_orientation = function() aim_updates = aim_updates + 1 end,
        profile = function() return { archetype = { name = "dauntless" } } end,
    }
    local ray_hits, raycasts, now = nil, 0, 0
    local function normal_projection(p)
        return vec(p.x, p.y + p.z * 10, 1), 1
    end
    local project = normal_projection
    local game_api = {
        modules = {
            ["scripts/utilities/breed"] = {
                is_player = function() return false end,
                unit_breed_or_nil = function() return breed end,
            },
            ["scripts/utilities/health"] = { is_ragdolled = function() return false end },
            ["scripts/utilities/attack/hit_zone"] = {
                get_name = function(_, actor) return actor.zone end,
                hit_zone_names = { afro = "afro", shield = "shield", captain_void_shield = "captain_void_shield" },
            },
            ["scripts/settings/buff/buff_settings"] = { keywords = {} },
            ["scripts/managers/ui/ui_fonts"] = { data_by_type = function() return { path = "test_font" } end },
        },
        globals = {
            math = setmetatable({ clamp = function(x, lo, hi) return math.max(lo, math.min(x, hi)) end }, { __index = math }),
            Unit = {
                alive = function(unit) return positions[unit] ~= nil end,
                node = function() return "j_head" end,
                world_position = function(unit, node)
                    local p = positions[unit]
                    return node == "j_head" and vec(p.x, p.y, p.z + 1.7) or p
                end,
            },
            ScriptUnit = { has_extension = extension, extension = extension },
            POSITION_LOOKUP = positions,
            Vector3 = vector3,
            Vector3Box = function(v)
                return {
                    unbox = function() return v end,
                    store = function(_, position) v = position end,
                }
            end,
            Vector2 = vec,
            Quaternion = { forward = function(rotation) return rotation end },
            Application = { user_setting = function() return {} end, main_world = function() return {} end },
            World = { physics_world = function() return {} end },
            Actor = { unit = function(actor) return actor.unit end },
            PhysicsWorld = { raycast = function() raycasts = raycasts + 1 return ray_hits end },
            Mouse = { button_index = function() return 1 end, button = function() return aim_held and 1 or 0 end },
            Camera = {
                world_position = function() return vec(0, 0, 0) end,
                world_rotation = function() return vec(0, 1, 0) end,
                near_range = function() return 0.05 end,
                world_to_screen = function(_, p) return project(p) end,
            },
            RESOLUTION_LOOKUP = { width = 100, height = 100 },
            Color = function(...) return { ... } end,
            Localize = function(name) localized = localized + 1 return name end,
            Gui = {
                rect = function(_, p, size, color) rects[#rects + 1] = { p = p, size = size, color = color } end,
                triangle = function(_, a, b, c, _, color) triangles[#triangles + 1] = { a, b, c, color = color } end,
            },
            Gui2 = {
                slug_text_max_extents = function(_, _, _, _, options)
                    assert(type(options) == "table")
                    return vec(-1, -2, 0), vec(29, 8, 0)
                end,
                slug_text = function(_, _, _, _, p) labels[#labels + 1] = p end,
            },
        },
    }
    local settings = {
        esp_style = "basic_boxes", draw_box = true, draw_name = true,
        enable_auto_guard = false, enable_triggerbot = true, enable_spread_compensation = false,
        priority_profile = "custom", target_snipers = 7, triggerbot_use_raycast = "off",
        wait_for_crits = false, wait_for_opening_salvo = false, use_mouse2_fallback = true,
        specials_only = false, ranged_regular_targeted_only = false,
        enable_fov_check = false, disable_when_teammates_are_dead = "change_fov", teammates_dead_fov_angle = 20,
    }
    local tested_mod, registered_hooks, _, set_player, game = load_supersyrum({}, settings, {}, game_api)
    set_player(player)
    game.Managers.player.local_player_safe = function() return player end
    game.Managers.player.human_players = function() return { player, teammate } end
    game.Managers.time = { time = function() return now end }
    game.Managers.state = {
        extension = { get_entities = function() return entities end },
        camera = { camera = function() return {} end },
        game_session = { connected_to_client = function() return true end },
    }

    local draw = registered_hooks["HudElementCrosshair.update"]
    draw({}, 0, 0, { gui = {} })
    assert(localized == 1 and #labels == 1, "Fully offscreen enemies should skip name drawing")
    assert(#rects == 4 and labels[1].x - 1 >= 0 and labels[1].y - 2 >= 0)
    assert(labels[1].x + 29 <= 100 and labels[1].y + 8 <= 100, "Edge labels should stay on screen")
    for _, rect in ipairs(rects) do
        assert(rect.p.x >= 0 and rect.p.x + rect.size.x <= 100)
        assert(rect.p.y >= 0 and rect.p.y + rect.size.y <= 100)
    end
    tested_mod:set("draw_box", false, true)
    draw({}, 0, 0, { gui = {} })
    assert(#rects == 4 and #labels == 2 and localized == 2, "Name-only mode should cull at the same screen edge")
    print("PASS Basic Boxes culling and clipping at screen edges")

    tested_mod:set("enable_esp", false, true)
    tested_mod.toggle_triggerbot(true)
    positions.first, positions.second = vec(-1, 10, 0), vec(1, 15, 0)
    local update = registered_hooks["PlayerUnitFirstPersonExtension.fixed_update"]
    local input_hook = registered_hooks["InputService._get"]
    local function shoots()
        return input_hook(function() return false end, { type = "Ingame" }, "action_one_hold")
    end

    update({}, "player", 0, 0, 1)
    assert(aim_updates == 1 and shoots(), "Gambits should acquire and fire in normal mode with ESP off")
    teammate_alive, health.first = false, 0
    update({}, "player", 0, 0, 2)
    assert(aim_updates == 2 and shoots(), "Narrow FoV should use the new target's health for the fire gate")
    health.second = 0
    assert(not shoots(), "Fire gate should use current health of the narrowed FoV target")
    update({}, "player", 0, 0, 3)
    assert(aim_updates == 2 and not shoots(), "Losing the target should clear automatic firing")
    health.second, aim_held = 100, false
    update({}, "player", 0, 0, 4)
    assert(aim_updates == 2 and not shoots(), "Releasing aim should leave fire control with the player")
    print("PASS Gambits aim and fire state across teammate mode and target changes")

    tested_mod:set("triggerbot_use_raycast", "on", true)
    tested_mod:set("triggerbot_weakspot_only", true, true)
    tested_mod:set("triggerbot_respect_priority", true, true)
    local head = { [1] = vec(60, 70, 0), [4] = { unit = "second", zone = "head" } }
    local torso = { [1] = vec(40, 50, 0), [4] = { unit = "second", zone = "torso" } }
    assert(not shoots(), "An empty ray should leave fire control with the player")
    ray_hits = { { [4] = {} }, head }
    assert(not shoots(), "A blocked ray should leave fire control with the player")
    ray_hits = { torso }
    assert(not shoots(), "Weakspot-only mode should reject a body hit")
    ray_hits = { torso, head }
    assert(shoots() and aim_updates == 2, "A priority weakspot should fire with aim released")
    tested_mod:set("target_snipers", 0, true)
    assert(not shoots(), "Respect Priority Targets should reject enemies set to Off")
    tested_mod:set("triggerbot_respect_priority", false, true)
    assert(shoots(), "Turning off the priority filter should allow the same weakspot")
    tested_mod:set("priority_profile", "veteran", true)
    tested_mod:set("veteran_wait_for_crits", false, true)
    assert(shoots(), "The active class's positive priority should take precedence over Custom")
    tested_mod:set("veteran_target_snipers", 0, true)
    assert(not shoots(), "The active class's Off priority should be applied immediately")
    assert(input_hook(function() return true end, { type = "Ingame" }, "action_one_hold"),
        "The automatic priority filter should preserve manual fire")
    print("PASS Gambits raycast-only fire, weakspots, cover, and active profile priorities")

    rects = {}
    local before = raycasts
    draw({}, 0, 0, { gui = {} })
    assert(#rects == 0, "Raycast lines default to off")
    tested_mod:set("show_raycast_lines", true, true)
    assert(not shoots(), "Ray visualization must preserve the fire decision")
    draw({}, 0, 0, { gui = {} })
    assert(#rects == 1 and raycasts == before + 1, "Draw the trigger ray with ESP off, using only the existing cast")
    assert(#triangles == 2, "The trace should draw exactly one straight segment")
    for _, triangle in ipairs(triangles) do
        local a, b, c = unpack(triangle)
        local area = (b.x - a.x) * (c.z - a.z) - (b.z - a.z) * (c.x - a.x)
        assert(area > 0, "HUD triangles must have visible area in the engine's X/Z plane")
    end
    local function trace_endpoints()
        local start_edge, finish_edge = triangles[#triangles - 1], triangles[#triangles]
        return (start_edge[1] + start_edge[2]) * 0.5, (finish_edge[2] + finish_edge[3]) * 0.5
    end
    local start, finish = trace_endpoints()
    assert(start.x == 0 and start.z == 10, "The line should start at the projected cast origin")
    assert(finish.x == 40 and finish.z == 50, "The trace should stop at the first physical enemy contact")
    assert(rects[1].color[3] == 255 and triangles[1].color[3] == 255,
        "Physical enemy contact should be green even when the fire rules reject it")
    now = 0.06
    draw({}, 0, 0, { gui = {} })
    assert(#rects == 2, "The trace should remain visible briefly after its last cast")
    now = 0.2
    draw({}, 0, 0, { gui = {} })
    assert(#rects == 2, "Old ray traces should expire")

    local ignored = { [1] = vec(8, 20, 0), [4] = { unit = "player" } }
    local wall = { [1] = vec(27, 38, 0), [4] = {} }
    ray_hits = { ignored, wall, head }
    assert(not shoots(), "The obstruction must still block automatic fire")
    draw({}, 0, 0, { gui = {} })
    _, finish = trace_endpoints()
    assert(finish.x == 27 and finish.z == 38 and rects[3].color[2] == 255 and rects[3].color[3] == 64,
        "A red trace should stop at the wall and ignore the player collider")

    local projected_points = {}
    project = function(p)
        projected_points[#projected_points + 1] = p
        return vec(50, 50, 1), p.y
    end
    ray_hits = nil
    rects, triangles = {}, {}
    before = raycasts
    assert(not shoots())
    draw({}, 0, 0, { gui = {} })
    assert(raycasts == before + 1 and #triangles == 0 and #rects == 1,
        "A head-on miss should show only a dot and use the existing cast")
    assert(rects[1].color[2] == 255 and rects[1].color[3] == 64)
    local clipped_start = projected_points[3]
    assert(math.abs(clipped_start.y - 0.051) < 0.000001 and clipped_start.x == 0 and clipped_start.z == 1,
        "Near-plane clipping must keep the visible start on the original ray")
    project = normal_projection

    tested_mod:set("show_raycast_lines", false, true)
    shoots()
    draw({}, 0, 0, { gui = {} })
    assert(#rects == 1, "Disabling the overlay should hide ray traces immediately")
    print("PASS raycast alignment, hit and miss colors, expiry, and independent ESP toggle")

    ray_hits = { torso, head }
    tested_mod:set("priority_profile", "auto", true)
    tested_mod:set("dauntless_wait_for_crits", false, true)
    tested_mod:set("dauntless_target_snipers", 0, true)
    assert(not shoots(), "Auto must select the Sisters Novitiate profile")
    breed.name = "chaos_poxwalker_spewer"
    assert(shoots(), "Spewers have an independent priority in the Sisters Novitiate profile")
    tested_mod:set("dauntless_target_spewers", 0, true)
    assert(not shoots(), "Sisters Novitiate can turn off automatic fire at Spewers")
    print("PASS Sisters Novitiate auto profile and Poxwalker Spewer priority")

    tested_mod:set("dauntless_target_spewers", 12, true)
    tested_mod:set("show_raycast_lines", true, true)
    rects, ray_hits = {}, nil
    aim_held, teammate_alive = true, true
    update({}, "player", 0, 0, 5)
    ray_hits = { { [1] = vec(40, 50, 0), [4] = {} } }
    assert(not shoots(), "The aim trace alone should not satisfy the triggerbot ray")
    draw({}, 0, 0, { gui = {} })
    assert(#rects == 2 and rects[1].color[2] == 52 and rects[2].color[2] == 255 and rects[2].color[3] == 64,
        "The HUD should draw cyan aim and red trigger traces together")
end

print("PASS SuperSyrum registration, feature toggles, and settings migration")
print("PASS legacy Emperor Vision style and global range migration")
print("PASS native outlines and Emperor Vision colors without external files, including filters, switches, and stock pings")
