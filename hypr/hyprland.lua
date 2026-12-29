local home   = os.getenv("HOME")
local hypr   = home .. "/.config/hypr"
package.path = package.path .. ";" .. home .. "/.config/caelestia/?.lua"

-- Create a file if it doesn't exist, optionally with initial content
local function maybe_create(file, content)
    local f = io.open(file)

    if f then
        f:close()
        return true
    end

    f = io.open(file, "w")
    if not f then return false end

    if content then f:write(content) end
    f:close()
    return true
end

-- Load a colour scheme file, or nil if it is missing, empty or broken
local function load_scheme(file)
    local chunk = loadfile(file)
    if not chunk then return nil end

    local ok, scheme = pcall(chunk)
    return ok and type(scheme) == "table" and scheme or nil
end

-- Copy src to dst, replacing whatever is there
local function copy(src, dst)
    local input = io.open(src, "r")
    if not input then return end

    local out = io.open(dst, "w")
    if out then
        out:write(input:read("*a"))
        out:close()
    end
    input:close()
end

-- Every other file needs the current colours, so without them no variable is set at all. Set them
-- to the defaults if they are missing or unreadable, e.g. left empty by a power off
local current_scheme = hypr .. "/scheme/current.lua"
local default_scheme = load_scheme(hypr .. "/scheme/default.lua") or {}
if not load_scheme(current_scheme) then
    copy(hypr .. "/scheme/default.lua", current_scheme)
end

if load_scheme(current_scheme) then
    -- Required rather than reused, so Hyprland reloads when the file changes
    local scheme = require("scheme.current")
    for name, colour in pairs(default_scheme) do
        if scheme[name] == nil then scheme[name] = colour end
    end
else
    -- The file can't be written
    package.loaded["scheme.current"] = default_scheme
end

-- User variables
local overrides = maybe_create(
    home .. "/.config/caelestia/hypr-vars.lua",
    "return {}\n"
) and require("hypr-vars") or {}

if type(overrides) == "table" then
    local vars = require("variables")
    for k, v in pairs(overrides) do
        vars[k] = v
    end
elseif overrides ~= nil then
    hl.notification.create({
        text    = "hypr-vars.lua does not return a table. Variable overrides will be ignored.",
        timeout = 5000,
        icon    = "error",
    })
end

-- Default monitor conf
hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = 1,
})

-- Configs
require("hyprland.env")
require("hyprland.general")
require("hyprland.input")
require("hyprland.misc")
require("hyprland.animations")
require("hyprland.decoration")
require("hyprland.group")
require("hyprland.execs")
require("hyprland.rules")
require("hyprland.gestures")
require("hyprland.keybinds")

-- User configs
if maybe_create(home .. "/.config/caelestia/hypr-user.lua") then
    require("hypr-user")
end

-- The monitor layout saved in the shell's settings, which it applies over everything above. Setting
-- it here as well means a reload, e.g. for a new wallpaper's colours, keeps it. Otherwise every
-- monitor goes back to the default until the shell notices, and the desktop slides into place again.
-- The rules must match the shell's own (services/Monitors.qml), or Hyprland applies them twice
local function load_monitors(file)
    local f = io.open(file, "r")
    if not f then return end
    local json = f:read("*a")
    f:close()

    -- A flat list of objects, which the shell writes itself
    for spec in json:gmatch("%b{}") do
        local function str(key) return spec:match('"' .. key .. '"%s*:%s*"([^"\\]*)"') end
        local function num(key) return tonumber(spec:match('"' .. key .. '"%s*:%s*(-?[%d.]+)')) end

        local name, resolution, rate = str("name"), str("resolution"), num("refreshRate")
        local x, y, scale = num("x"), num("y"), num("scale")

        -- One that is switched off is left to the shell, which knows whether another is connected
        if not spec:match('"disabled"%s*:%s*true') and name and resolution and rate and x and y and scale then
            local mirror = str("mirror")
            hl.monitor({
                output    = name,
                disabled  = false,
                mirror    = mirror and mirror ~= "" and mirror or "none",
                mode      = string.format("%s@%.3f", resolution, rate),
                position  = string.format("%dx%d", math.floor(x + 0.5), math.floor(y + 0.5)),
                scale     = scale,
                transform = num("transform") or 0,
            })
        end
    end
end

local state = os.getenv("XDG_STATE_HOME")
if not state or state == "" then state = home .. "/.local/state" end
pcall(load_monitors, state .. "/caelestia/monitors.json")
