local mod = get_mod("supersyrum")
local config = mod:io_dofile("supersyrum/scripts/mods/supersyrum/outlines_config")
local refresh_interval = 0.15
local enabled = false
local remaining = 0
local current_system
local applied = {}
local templates = {}

local function minion_alive(unit)
    return HEALTH_ALIVE and HEALTH_ALIVE[unit]
end

for _, color in ipairs(config.palette) do
    local name = "supersyrum_outline_" .. color.id
    -- Higher numerical priority lets game pings and ability markers take over.
    templates[name] = {
        priority = 128,
        color = color.rgb,
        material_layers = { "minion_outline" },
        visibility_check = minion_alive,
    }
    templates[name .. "_cover"] = {
        priority = 128,
        color = color.rgb,
        material_layers = { "minion_outline", "minion_outline_reversed_depth" },
        visibility_check = minion_alive,
    }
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

local function category_for(breed)
    local tags = breed.tags or {}
    if breed.is_boss then
        return "boss"
    elseif tags.special then
        return "special"
    elseif tags.elite or tags.ritualist then
        return "elite"
    end
    return "regular"
end

local function wanted_slot(unit, extension, player_position, distance_squared, slots)
    if extension.name ~= "MinionOutlineExtension" or not minion_alive(unit) then
        return
    end

    local position = Unit.world_position(unit, 1)
    if Vector3.length_squared(position - player_position) > distance_squared then
        return
    end

    local data = ScriptUnit.has_extension(unit, "unit_data_system")
    local breed = data and data:breed()
    if breed and (not extension.outline_config or ScriptUnit.has_extension(unit, "visual_loadout_system")) then
        return slots[category_for(breed)]
    end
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
    local slots = {}
    for _, category in ipairs(config.categories) do
        local id = "outlines_" .. category.id
        if mod:get(id .. "_enabled") then
            local color = mod:get(id .. "_color") or category.color
            local slot = "supersyrum_outline_" .. color .. suffix
            slots[category.id] = templates[slot] and slot or "supersyrum_outline_" .. category.color .. suffix
        end
    end

    local units = system._unit_extension_data
    for unit in pairs(applied) do
        if not units[unit] then
            applied[unit] = nil
        end
    end
    local enemy_sides = player_side.enemy_sides_lookup
    for unit, extension in pairs(units) do
        local slot = enemy_sides[sides[unit]] and wanted_slot(unit, extension, player_position, distance_squared, slots)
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
    refresh = function() remaining = 0 end,
}
