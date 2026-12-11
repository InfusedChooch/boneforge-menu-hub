local mod = get_mod("supersyrum")
local config = mod:io_dofile("supersyrum/scripts/mods/supersyrum/esp_data").outlines
local refresh_interval = 0.15
local enabled = false
local remaining = 0
local current_system
local applied = {}
local templates = {}
local emperor_slots, emperor_cover_slots = {}, {}
local breed_overrides, variant_slots = {}, {}

local function minion_alive(unit)
    return HEALTH_ALIVE and HEALTH_ALIVE[unit]
end

local function register_color(name, rgb)
    -- Higher numerical priority lets game pings and ability markers take over.
    templates[name] = {
        priority = 128,
        color = rgb,
        material_layers = { "minion_outline" },
        visibility_check = minion_alive,
    }
    templates[name .. "_cover"] = {
        priority = 128,
        color = rgb,
        material_layers = { "minion_outline", "minion_outline_reversed_depth" },
        visibility_check = minion_alive,
    }
end

for _, color in ipairs(config.palette) do
    register_color("supersyrum_outline_" .. color.id, color.rgb)
end
for id, rgb in pairs(config.emperor_vision_colors) do
    local name = "supersyrum_outline_emperor_" .. id
    register_color(name, { rgb[1] / 255, rgb[2] / 255, rgb[3] / 255 })
    emperor_slots[id], emperor_cover_slots[id] = name, name .. "_cover"
end

local function world_systems()
    local extensions = Managers.state and Managers.state.extension
    if extensions then
        return extensions:system("outline_system"), extensions:system("side_system")
    end
end

local function remove_outlines()
    local system = world_systems()
    if system and system == current_system then
        for unit, slot in pairs(applied) do
            if system._unit_extension_data[unit] then
                system:remove_outline(unit, slot)
            end
        end
    end
    applied = {}
end

local function override_for(breed_name)
    if not breed_name then return end

    local override = breed_overrides[breed_name]
    if override == nil then
        local prefix = "outlines_breed_" .. breed_name .. "_"
        override = false
        if mod:get(prefix .. "override") then
            local distance = mod:get(prefix .. "distance") or 0
            override = {
                enabled = mod:get(prefix .. "enabled") ~= false,
                distance_squared = distance > 0 and distance * distance or nil,
                visibility = mod:get(prefix .. "visibility") or 100,
                los_behavior = mod:get(prefix .. "los_behavior"),
            }
            if mod:get(prefix .. "custom_color") then
                override.color = {
                    (mod:get(prefix .. "color_r") or 255) / 255,
                    (mod:get(prefix .. "color_g") or 255) / 255,
                    (mod:get(prefix .. "color_b") or 255) / 255,
                }
            end
        end
        breed_overrides[breed_name] = override
    end
    return override or nil
end

local function has_line_of_sight(options, position)
    if not options.physics_world then return false end

    if not options.eye_position then
        local camera_manager = Managers.state.camera
        local viewport = options.viewport
        local camera = camera_manager and viewport and camera_manager:camera(viewport)
        options.eye_position = camera and Camera.world_position(camera)
            or options.player_position + Vector3(0, 0, 1)
    end
    local offset = position + Vector3(0, 0, 1) - options.eye_position
    local distance = Vector3.length(offset)
    return distance <= 0.001 or not PhysicsWorld.raycast(
        options.physics_world, options.eye_position, offset / distance, distance,
        "any", "types", "statics", "collision_filter", "filter_ray_aim_assist_line_of_sight"
    )
end

local function colored_slot(slot, breed_name, custom_rgb, visibility)
    if not custom_rgb and visibility >= 100 then return slot end

    local name = custom_rgb and "supersyrum_outline_breed_" .. breed_name
        or slot .. "_visibility_" .. visibility
    if not variant_slots[name] then
        local template = templates[slot]
        local rgb = custom_rgb or template.color
        local strength = visibility / 100
        templates[name] = {
            priority = template.priority,
            color = { rgb[1] * strength, rgb[2] * strength, rgb[3] * strength },
            material_layers = template.material_layers,
            visibility_check = template.visibility_check,
        }
        variant_slots[name] = true
    end
    return name
end

local function wanted_slot(unit, extension, options)
    if extension.name ~= "MinionOutlineExtension" or not minion_alive(unit) then
        return
    end

    local data = ScriptUnit.has_extension(unit, "unit_data_system")
    local breed = data and data:breed()
    if not breed or (extension.outline_config and not ScriptUnit.has_extension(unit, "visual_loadout_system")) then
        return
    end

    local category = config.category_for(breed)
    local override = override_for(breed.name)
    if (override and not override.enabled) or (not override and not options.categories[category]) then
        return
    end

    local distance_squared = options.distance_squared
    local visibility = options.visibility
    if override and not options.global_override then
        distance_squared = override.distance_squared or distance_squared
        visibility = override.visibility
    end
    if visibility <= 0 then return end

    local position = Unit.world_position(unit, 1)
    if Vector3.length_squared(position - options.player_position) > distance_squared then
        return
    end

    local los = override and override.los_behavior
    local needs_los = los == "enabled" or (los ~= "disabled" and options.require_los)
    if needs_los and not has_line_of_sight(options, position) then return end

    local preset = options.preset_slots
    local slot = preset and preset[config.emperor_color_for(category, breed.tags or {})] or options.slots[category]
    return colored_slot(slot, breed.name, override and override.color, visibility)
end

local function update(dt)
    if not enabled then
        return
    end
    remaining = remaining - dt
    if remaining > 0 then
        return
    end
    remaining = refresh_interval

    local system, side_system = world_systems()
    if current_system ~= system then
        current_system = system
        applied = {}
    end
    if not system or not side_system then
        remove_outlines()
        return
    end

    local player = Managers.player and Managers.player:local_player_safe(1)
    local player_unit = player and player.player_unit
    local sides = side_system.side_by_unit
    local player_side = player_unit and sides[player_unit]
    if not player_side or not ALIVE[player_unit] then
        remove_outlines()
        return
    end

    local player_position = Unit.world_position(player_unit, 1)
    local range = tonumber(mod:get("outlines_range")) or config.default_range
    local distance_squared = range * range
    local suffix = mod:get("outlines_through_cover") and "_cover" or ""
    local preset_slots
    if mod:get("outlines_color_preset") == "emperor_vision" then
        preset_slots = suffix == "_cover" and emperor_cover_slots or emperor_slots
    end
    local slots = {}
    local categories = {}
    for _, category in ipairs(config.categories) do
        local id = "outlines_" .. category.id
        categories[category.id] = mod:get(id .. "_enabled")
        local color = mod:get(id .. "_color") or category.color
        local slot = "supersyrum_outline_" .. color .. suffix
        slots[category.id] = templates[slot] and slot or "supersyrum_outline_" .. category.color .. suffix
    end
    local global_override = mod:get("outlines_global_override")
    local options = {
        player_position = player_position, viewport = player.viewport_name, physics_world = system._physics_world,
        distance_squared = distance_squared, categories = categories, slots = slots, preset_slots = preset_slots,
        global_override = global_override, visibility = global_override and mod:get("outlines_global_visibility") or 100,
        require_los = mod:get("outlines_require_line_of_sight"),
    }

    local units = system._unit_extension_data
    for unit in pairs(applied) do
        if not units[unit] then
            applied[unit] = nil
        end
    end
    local enemy_sides = player_side.enemy_sides_lookup
    for unit, extension in pairs(units) do
        local slot = enemy_sides[sides[unit]]
            and wanted_slot(unit, extension, options)
        local old = applied[unit]
        if old and old ~= slot then
            system:remove_outline(unit, old)
            applied[unit] = nil
        end
        if slot then
            if system:has_outline(unit, slot) then
                applied[unit] = slot
            elseif not extension.outlines[1] then
                extension.settings[slot] = templates[slot]
                system:add_outline(unit, slot)
                applied[unit] = slot
            end
        end
    end
end

return {
    update = update,
    set_enabled = function(value)
        if not value and enabled then
            remove_outlines()
        end
        enabled = value
        remaining = 0
    end,
    refresh = function()
        remove_outlines()
        breed_overrides = {}
        for slot in pairs(variant_slots) do
            templates[slot] = nil
        end
        variant_slots = {}
        remaining = 0
    end,
}
