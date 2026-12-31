--[[----------------------------------------------------------------------------
    AssistantButtonVisualizer - Core
    Addon namespace, event dispatching, internal message bus and shared helpers.

    Every other file receives the same private namespace table (`ns`) through
    the vararg passed by the client when the file is loaded.
------------------------------------------------------------------------------]]

local ADDON_NAME, ns = ...

-- The addon was called Assistant Button Visualizer until 2.1.0. Its folder, its files and what it saves keep that name:
-- the game saves the settings under it, and players would lose them.
ns.name = ADDON_NAME
ns.title = "This One!"

-- Expose the namespace globally for debugging (/dump AssistantButtonVisualizer)
-- and for the addon compartment callback, which must be reachable by name.
_G.AssistantButtonVisualizer = ns

--------------------------------------------------------------------------------
-- Module registry
--------------------------------------------------------------------------------

-- Modules are plain tables stored on the namespace. The bootstrap calls their
-- optional lifecycle hooks in registration order (which follows the TOC order):
--   module:OnInitialize()  saved variables are available (ADDON_LOADED)
--   module:OnLogin()       character data is available (PLAYER_LOGIN)
ns.modules = {}

--- Creates and registers a new module, also reachable as ns[name].
function ns:NewModule(name)
    local module = { moduleName = name }
    ns[name] = module
    ns.modules[#ns.modules + 1] = module
    return module
end

--- Invokes a lifecycle hook on every module that implements it.
function ns:CallModules(hook, ...)
    for i = 1, #ns.modules do
        local module = ns.modules[i]
        if module[hook] then
            module[hook](module, ...)
        end
    end
end

--------------------------------------------------------------------------------
-- Game event dispatching
--------------------------------------------------------------------------------

local eventFrame = CreateFrame("Frame")
local eventHandlers = {}

--- Registers a handler for a game event. Several handlers per event are allowed.
--- @param event string
--- @param handler fun(event: string, ...)
function ns:RegisterEvent(event, handler)
    local handlers = eventHandlers[event]
    if not handlers then
        handlers = {}
        eventHandlers[event] = handlers
        eventFrame:RegisterEvent(event)
    end
    handlers[#handlers + 1] = handler
end

eventFrame:SetScript("OnEvent", function(_, event, ...)
    local handlers = eventHandlers[event]
    if not handlers then
        return
    end
    for i = 1, #handlers do
        handlers[i](event, ...)
    end
end)

--------------------------------------------------------------------------------
-- Internal message bus (decouples the modules from the UI)
--------------------------------------------------------------------------------

--- Every message, with what goes along with it. Asking for one that is not here is an error: nobody would hear it.
ns.MESSAGES = setmetatable({
    SETTINGS_CHANGED = "ABV_SETTINGS_CHANGED", -- a setting of the active profile
    PROFILE_CHANGED = "ABV_PROFILE_CHANGED", -- name of the active one: it is another, or all its settings are
    PROFILE_DELETED = "ABV_PROFILE_DELETED", -- name of the one that is no longer there, never the active one
    POSITION_CHANGED = "ABV_POSITION_CHANGED", -- the button goes back to the center
    LOCALE_CHANGED = "ABV_LOCALE_CHANGED", -- code of the language that the texts have now
    MOVER_CHANGED = "ABV_MOVER_CHANGED", -- whether the button is being moved
}, {
    __index = function(_, name)
        error("unknown message: " .. tostring(name), 2)
    end,
})

local messageHandlers = {}

--- Subscribes to a message of ns.MESSAGES.
function ns:RegisterMessage(message, handler)
    local handlers = messageHandlers[message]
    if not handlers then
        handlers = {}
        messageHandlers[message] = handlers
    end
    handlers[#handlers + 1] = handler
end

--- Sends a message of ns.MESSAGES to every subscriber.
function ns:SendMessage(message, ...)
    local handlers = messageHandlers[message]
    if not handlers then
        return
    end
    for i = 1, #handlers do
        handlers[i](message, ...)
    end
end

--------------------------------------------------------------------------------
-- Output
--------------------------------------------------------------------------------

local CHAT_PREFIX = "|cff3fd47bThis One!|r: "

--- Prints a message to the default chat frame with the addon prefix.
function ns:Print(message, ...)
    if select("#", ...) > 0 then
        message = message:format(...)
    end
    DEFAULT_CHAT_FRAME:AddMessage(CHAT_PREFIX .. tostring(message))
end

--------------------------------------------------------------------------------
-- Generic helpers
--------------------------------------------------------------------------------

--- Clamps a number into the [low, high] range.
function ns.Clamp(value, low, high)
    if value < low then
        return low
    elseif value > high then
        return high
    end
    return value
end

--- Rounds a number to the given amount of decimals.
function ns.Round(value, decimals)
    local factor = 10 ^ (decimals or 0)
    return math.floor(value * factor + 0.5) / factor
end

--- Returns a deep copy of a plain data table.
function ns.DeepCopy(source)
    if type(source) ~= "table" then
        return source
    end
    local copy = {}
    for key, value in pairs(source) do
        copy[key] = ns.DeepCopy(value)
    end
    return copy
end
