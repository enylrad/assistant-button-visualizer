--[[----------------------------------------------------------------------------
    The game, as far as Core/ can see it: made-up answers for its API, and events
    that a test fires.

    A test changes the fields of `game` and then fires the event the client
    would send. An API that is not here is nil: add it when Core/ starts using
    it, with the answer the client of Retail gives.
------------------------------------------------------------------------------]]

local RETAIL = 1 -- WOW_PROJECT_MAINLINE
local INTERFACE = 120107

local game = {
    ASSISTANT_SPELL = 1229376, -- the Assistant Button itself
    locale = "enUS",
    name = "Bruna",
    realm = "Sanguino",
    specialization = "Fury", -- nil for a character too young to have one
    isInCombat = false,
    chat = {}, -- lines printed in the chat
    actions = {}, -- what each slot of the action bars holds: { type, id }
}

--------------------------------------------------------------------------------
-- Events and time
--------------------------------------------------------------------------------

local frames, timers = {}, {}

--- Sends an event to every frame that registered it.
function game.fire(event, ...)
    for _, frame in ipairs(frames) do
        if frame.events[event] and frame.scripts.OnEvent then
            frame.scripts.OnEvent(frame, event, ...)
        end
    end
end

--- Starts the game again: nothing of the addon that was loaded before hears an event. The saved variables stay.
function game.restart()
    frames, timers = {}, {}
end

--- Runs what the addon had left for later.
function game.runTimers()
    local due = timers
    timers = {}
    for _, run in ipairs(due) do
        run()
    end
end

function _G.CreateFrame()
    local frame = { events = {}, scripts = {} }
    function frame:RegisterEvent(event)
        self.events[event] = true
    end
    function frame:SetScript(script, handler)
        self.scripts[script] = handler
    end
    frames[#frames + 1] = frame
    return frame
end

_G.C_EventUtils = {
    IsEventValid = function()
        return true
    end,
}

_G.C_Timer = {
    After = function(_, run)
        timers[#timers + 1] = run
    end,
}

--------------------------------------------------------------------------------
-- Client
--------------------------------------------------------------------------------

_G.WOW_PROJECT_MAINLINE = RETAIL
_G.WOW_PROJECT_ID = RETAIL
_G.SlashCmdList = {}
_G.DEFAULT_CHAT_FRAME = {
    AddMessage = function(_, text)
        game.chat[#game.chat + 1] = text
    end,
}

function _G.GetBuildInfo()
    return "12.1.7", "71586", "", INTERFACE
end

function _G.GetLocale()
    return game.locale
end

function _G.tContains(list, wanted)
    for _, value in pairs(list) do
        if value == wanted then
            return true
        end
    end
    return false
end

function _G.wipe(list)
    for key in pairs(list) do
        list[key] = nil
    end
    return list
end

--------------------------------------------------------------------------------
-- The character
--------------------------------------------------------------------------------

function _G.UnitName(unit)
    return unit == "player" and game.name or nil
end

function _G.GetRealmName()
    return game.realm
end

function _G.GetSpecialization()
    return game.specialization and 1 or nil
end

function _G.GetSpecializationInfo()
    return 1, game.specialization
end

function _G.InCombatLockdown()
    return game.isInCombat
end

_G.C_AssistedCombat = {
    GetNextCastSpell = function() end,
    GetActionSpell = function()
        return game.ASSISTANT_SPELL
    end,
}

--------------------------------------------------------------------------------
-- The action bars
--------------------------------------------------------------------------------

function _G.GetActionInfo(slot)
    return unpack(game.actions[slot] or {})
end

function _G.PickupAction(slot)
    assert(not game.isInCombat, "the game does not let an addon change the action bars in combat")
    game.actions[slot] = nil
end

function _G.ClearCursor() end

-- The game has none of these, so code that uses one must fail here too.
for _, name in ipairs({ "debug", "dofile", "io", "loadfile", "module", "os", "package", "require" }) do
    _G[name] = nil
end

return game
