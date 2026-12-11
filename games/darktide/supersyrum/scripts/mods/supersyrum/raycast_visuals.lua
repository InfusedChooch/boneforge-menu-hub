local ScriptGui = require("scripts/foundation/utilities/script_gui")
local samples = {}
local lifetime = 0.12

local function record(kind, origin, endpoint)
    samples[kind] = {
        origin = Vector3Box(origin),
        endpoint = Vector3Box(endpoint),
        expires = Managers.time:time("main") + lifetime,
    }
end

local function draw_sample(gui, camera, sample, color, size, now)
    if not sample or sample.expires <= now then
        return
    end

    local origin = sample.origin:unbox()
    local endpoint = sample.endpoint:unbox()
    local finish, depth = Camera.world_to_screen(camera, endpoint)
    if not finish or not depth or depth <= 0 then
        return
    end

    -- Start just in front of the camera's near plane, on the same ray.
    local offset = endpoint - origin
    local length = Vector3.length(offset)
    if length > 0.4 then
        local start, start_depth = Camera.world_to_screen(camera, origin + offset * (0.4 / length))
        if start and start_depth and start_depth > 0 then
            local dx, dy = finish.x - start.x, finish.y - start.y
            if dx * dx + dy * dy > 1 then
                ScriptGui.hud_line(gui, Vector2(start.x, start.y), Vector2(finish.x, finish.y), 999, 2, color)
            end
        end
    end

    -- A ray along the camera axis projects to a point.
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
    draw_sample(gui, camera, samples.trigger, Color(255, 255, 171, 56), 5, now)
end

return {
    record = record,
    draw = draw,
    clear = function() samples = {} end,
}
