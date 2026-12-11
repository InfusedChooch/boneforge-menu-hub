local samples = {}
local aim_lifetime = 0.12
local trigger_lifetime = 0.3

local function record(kind, origin, endpoint)
    samples[kind] = {
        origin = Vector3Box(origin),
        endpoint = Vector3Box(endpoint),
        expires = Managers.time:time("main") + (kind == "trigger" and trigger_lifetime or aim_lifetime),
    }
end

local function project_muzzle(camera, player_unit)
    local loadout = ScriptUnit.has_extension(player_unit, "visual_loadout_system")
    local fx = ScriptUnit.has_extension(player_unit, "fx_system")
    local sources = loadout and loadout:source_fx_for_slot(loadout:currently_wielded_slot())
    if not fx or not sources or not sources._muzzle then
        return nil
    end

    -- A weapon being unequipped can have a source name before its spawner is available.
    local ok, unit, node = pcall(fx.vfx_spawner_unit_and_node, fx, sources._muzzle)
    if not ok or not unit or not node or not Unit.alive(unit) then
        return nil
    end

    local position, depth = Camera.world_to_screen(camera, Unit.world_position(unit, node))
    if position and depth and depth > 0 and position.x >= 0 and position.x <= RESOLUTION_LOOKUP.width
        and position.y >= 0 and position.y <= RESOLUTION_LOOKUP.height then
        return position
    end
end

local function project_aim_origin(camera, origin, endpoint)
    -- Start just in front of the camera's near plane, on the same ray.
    local offset = endpoint - origin
    local length = Vector3.length(offset)
    if length > 0.4 then
        local start, depth = Camera.world_to_screen(camera, origin + offset * (0.4 / length))
        if depth and depth > 0 then
            return start
        end
    end
end

local function draw_line(gui, start, finish, width, color)
    local dx, dy = finish.x - start.x, finish.y - start.y
    local length = math.sqrt(dx * dx + dy * dy)
    if length <= 1 then
        return
    end

    local half_width = width / (2 * length)
    local x, y = -dy * half_width, dx * half_width
    -- Gui.triangle uses X/Z for HUD coordinates, with the layer supplied separately.
    local a = Vector3(start.x + x, 0, start.y + y)
    local b = Vector3(start.x - x, 0, start.y - y)
    local c = Vector3(finish.x - x, 0, finish.y - y)
    local d = Vector3(finish.x + x, 0, finish.y + y)
    Gui.triangle(gui, a, b, c, 999, color)
    Gui.triangle(gui, a, c, d, 999, color)
end

local function draw_sample(gui, camera, sample, color, size, now, trigger_player_unit)
    if not sample or sample.expires <= now then
        return
    end

    local origin = sample.origin:unbox()
    local endpoint = sample.endpoint:unbox()
    local finish, depth = Camera.world_to_screen(camera, endpoint)
    if not finish or not depth or depth <= 0 then
        return
    end
    if finish.x < 0 or finish.x > RESOLUTION_LOOKUP.width or finish.y < 0 or finish.y > RESOLUTION_LOOKUP.height then
        return
    end

    local start
    local width = 2
    if trigger_player_unit then
        start = project_muzzle(camera, trigger_player_unit)
        if not start or (start.x - finish.x)^2 + (start.y - finish.y)^2 < 36 then
            -- Preserve a visible line when the muzzle is hidden or aligned with the reticle.
            start = Vector2(RESOLUTION_LOOKUP.width * 0.62, RESOLUTION_LOOKUP.height * 0.38)
        end
        width = 3
    else
        start = project_aim_origin(camera, origin, endpoint)
    end
    if start then
        draw_line(gui, start, finish, width, color)
    end

    local half = size * 0.5
    Gui.rect(gui, Vector3(finish.x - half, finish.y - half, 999), Vector2(size, size), color)
end

local function draw(ui_renderer)
    local gui = ui_renderer and ui_renderer.gui
    local player = gui and Managers.player and Managers.player:local_player(1)
    local camera_manager = player and Managers.state and Managers.state.camera
    local camera = camera_manager and camera_manager:camera(player.viewport_name)
    if not camera then
        return
    end

    local now = Managers.time:time("main")
    draw_sample(gui, camera, samples.aim, Color(255, 52, 216, 245), 9, now)
    draw_sample(gui, camera, samples.trigger, Color(255, 255, 171, 56), 7, now, player.player_unit)
end

return {
    record = record,
    draw = draw,
    clear = function() samples = {} end,
}
