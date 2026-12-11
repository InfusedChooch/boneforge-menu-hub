local samples = {}
local lifetime = 0.12

local function record(kind, origin, endpoint)
    local sample = {
        origin = Vector3Box(origin),
        endpoint = Vector3Box(endpoint),
        expires = Managers.time:time("main") + lifetime,
    }
    samples[kind] = sample
    return sample
end

local function project_start(camera, origin, endpoint, end_depth, near)
    local start, start_depth = Camera.world_to_screen(camera, origin)
    if not start_depth then
        return
    end
    if start_depth >= near then
        return start
    end

    -- Clip the original segment where it crosses the camera's near plane.
    local fraction = (near - start_depth) / (end_depth - start_depth)
    return Camera.world_to_screen(camera, origin + (endpoint - origin) * fraction)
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

local function draw_sample(gui, camera, sample, color, size, width, now)
    if not sample or sample.expires <= now then
        return
    end

    local origin = sample.origin:unbox()
    local endpoint = sample.endpoint:unbox()
    local finish, depth = Camera.world_to_screen(camera, endpoint)
    local near = Camera.near_range(camera) + 0.001
    if not finish or not depth or depth < near then
        return
    end
    if finish.x < 0 or finish.x > RESOLUTION_LOOKUP.width or finish.y < 0 or finish.y > RESOLUTION_LOOKUP.height then
        return
    end

    local start = project_start(camera, origin, endpoint, depth, near)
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
    draw_sample(gui, camera, samples.aim, Color(255, 52, 216, 245), 9, 2, now)
    local trigger = samples.trigger
    if trigger then
        local color = trigger.hit_enemy and Color(255, 80, 255, 118) or Color(255, 255, 64, 64)
        draw_sample(gui, camera, trigger, color, 7, 3, now)
    end
end

return {
    record = record,
    draw = draw,
    clear = function() samples = {} end,
}
