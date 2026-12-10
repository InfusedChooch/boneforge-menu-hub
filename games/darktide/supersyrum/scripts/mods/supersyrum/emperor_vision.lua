local host = get_mod("supersyrum")
local source_path = "emperor_vision/scripts/mods/emperor_vision/"
local bundled_path = "supersyrum/vendor/emperor_vision/"
local config_path = source_path .. "emperor_vision_config"
local settings_prefix = "emperor_vision_"
local loader = Mods and Mods.lua
if not loader or get_mod("emperor_vision") then
    return
end

local function read_scripts(directory)
    local sources = {}
    for _, name in ipairs({ "emperor_vision", "emperor_vision_data", "emperor_vision_config", "emperor_vision_localization" }) do
        local filename = "../mods/" .. directory .. name .. ".lua"
        local file = loader.io.open(filename, "r")
        if not file then
            return
        end
        local contents = file:read("*all")
        file:close()
        if not contents then
            return
        end
        sources[source_path .. name] = { contents = contents, filename = filename }
    end
    return sources
end

local directory = bundled_path
local scripts = read_scripts(directory)
if not scripts then
    directory = source_path
    scripts = read_scripts(directory)
end
if not scripts then
    return
end

local renderer = { enabled = false }
local on_outline_extension_added
local config
local strings
local language = Application.user_setting("language_id")
local env = setmetatable({
    get_mod = function(id)
        if id == "emperor_vision" then
            return renderer
        end
        return get_mod(id)
    end,
}, { __index = getfenv(1) })

function renderer:io_dofile(path)
    if path == config_path and config then
        return config
    end
    local source = assert(scripts[path], "Unexpected Emperor Vision script: " .. path)
    local chunk = assert(loader.loadstring(source.contents, "@" .. source.filename))
    setfenv(chunk, env)
    local result = chunk()
    if path == config_path then
        config = result
    end
    return result
end

function renderer:localize(id)
    local translations = strings[id]
    return translations and (translations[language] or translations.en) or id
end

function renderer:get(id)
    return host:get(settings_prefix .. id)
end

function renderer:command(name, description)
    if name == "ev" then
        host:command(name, description, function()
            host.toggle_emperor_vision()
        end)
    end
end

for _, method in ipairs({ "hook", "hook_require" }) do
    renderer[method] = function(_, ...)
        return host[method](host, ...)
    end
end

function renderer:hook_safe(class, method, callback)
    if class == CLASS.OutlineSystem and method == "on_add_extension" then
        on_outline_extension_added = callback
    end
    return host:hook_safe(class, method, callback)
end

strings = renderer:io_dofile(source_path .. "emperor_vision_localization")

local function prepare_widgets(widgets)
    for _, widget in ipairs(widgets) do
        widget.setting_id = settings_prefix .. widget.setting_id
        widget.tab = nil
        if widget.sub_widgets then
            prepare_widgets(widget.sub_widgets)
        end
    end
end

local function load_widgets()
    local widgets = renderer:io_dofile(source_path .. "emperor_vision_data").options.widgets
    prepare_widgets(widgets)

    local page_by_category = {
        captain = "outline_bosses", monster = "outline_bosses", witch = "outline_bosses",
        elite = "outline_elites", far = "outline_elites", shield = "outline_elites",
        disabler = "outline_specials", sniper = "outline_specials", special = "outline_specials",
    }
    local pages = {}
    if config and config.get_ordered_breed_entries and config.get_setting_ids then
        for _, entry in ipairs(config.get_ordered_breed_entries()) do
            local group_id = config.get_setting_ids(entry.breed_name).group
            pages[settings_prefix .. group_id] = page_by_category[entry.category] or "outline_other"
        end
        if config.UNKNOWN_BREED_KEY then
            local group_id = config.get_setting_ids(config.UNKNOWN_BREED_KEY).group
            pages[settings_prefix .. group_id] = "outline_other"
        end
    end
    return widgets, pages
end

local function load_renderer()
    renderer:io_dofile(source_path .. "emperor_vision")
    host:info("Loaded Emperor Vision from mods/%s", directory)

    if on_outline_extension_added then
        local enable = renderer.on_enabled
        local refresh_existing = false
        renderer.on_enabled = function(...)
            enable(...)
            refresh_existing = true
        end

        host:hook_safe(CLASS.OutlineSystem, "update", function(system)
            if not refresh_existing or not renderer.enabled then
                return
            end
            local player = Managers.player and Managers.player:local_player(1)
            if not player or not player.player_unit or not ALIVE[player.player_unit] then
                return
            end

            -- Restore living minions that the renderer's proximity scan may miss.
            refresh_existing = false
            for unit, extension in pairs(system._unit_extension_data) do
                if HEALTH_ALIVE[unit] and extension.name == "MinionOutlineExtension" then
                    on_outline_extension_added(system, nil, unit, extension.name)
                end
            end
        end)
    end

    return renderer
end

return {
    settings_prefix = settings_prefix,
    load_widgets = load_widgets,
    load_renderer = load_renderer,
}
