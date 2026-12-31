--[[----------------------------------------------------------------------------
    The game, as far as Core/ can see it: made-up answers for its API, and events
    that a test fires.

    A test changes the fields of `game` and then fires the event the client
    would send. An API that is not here is nil: add it when Core/ starts using
    it, with the answer the client gives.
------------------------------------------------------------------------------]]

local game = {
    ASSISTANT_SPELL = 1229376, -- the Assistant Button itself
    time = 0, -- seconds, the same until a test lets some pass
    locale = "enUS",
    name = "Bruna",
    realm = "Sanguino",
    specialization = "Fury", -- nil for a character too young to have one
    isInCombat = false,
    isMounted = false,
    isInInstance = false,
    target = nil, -- of the player: { isDead, canAttack }
    suggestion = nil, -- the spell that the assisted combat suggests
    unavailableReason = nil, -- why the game has no suggestions for the character, or nil if it has them
    isInRange = nil, -- whether the target is, or nil for a spell that has no range
    isUsable = true,
    lacksPower = false,
    cooldown = nil, -- the object that says how long a spell takes to be ready
    cooldownReads = 0, -- how many times it was asked for
    settings = {}, -- the ones of the client that a test changes, as texts
    chat = {}, -- lines printed in the chat
    actions = {}, -- what each slot of the action bars holds: { type, id }
}

--------------------------------------------------------------------------------
-- Secret values
--------------------------------------------------------------------------------

local secrets = {}
local secretModel = newproxy(true)
for _, use in ipairs({ "add", "call", "concat", "div", "eq", "index", "le", "len", "lt", "mul", "newindex", "sub" }) do
    getmetatable(secretModel)["__" .. use] = function()
        error("a secret value was used", 2)
    end
end

--- Returns a new value that the game hides. Using it is an error, also comparing it with another one. Lua 5.1 lets it
--- be compared with nil or a number without one, unlike the game, so a test looks at what the addon does after it.
function game.newSecret()
    local secret = newproxy(secretModel)
    secrets[secret] = true
    return secret
end

function _G.issecretvalue(value)
    return value ~= nil and secrets[value] == true
end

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

_G.C_Timer = {
    After = function(_, run)
        timers[#timers + 1] = run
    end,
}

--------------------------------------------------------------------------------
-- Client
--------------------------------------------------------------------------------

_G.SlashCmdList = {}

function _G.strtrim(text)
    return text:match("^%s*(.-)%s*$")
end
_G.DEFAULT_CHAT_FRAME = {
    AddMessage = function(_, text)
        game.chat[#game.chat + 1] = text
    end,
}

function _G.GetTime()
    return game.time
end

function _G.GetLocale()
    return game.locale
end

function _G.GetCVar(name)
    return game.settings[name]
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

_G.C_SpecializationInfo = {
    GetSpecialization = function()
        return game.specialization and 1 or nil
    end,
    GetSpecializationInfo = function()
        return 1, game.specialization
    end,
}

function _G.InCombatLockdown()
    return game.isInCombat
end

function _G.UnitAffectingCombat()
    return game.isInCombat
end

function _G.IsMounted()
    return game.isMounted
end

function _G.IsInInstance()
    return game.isInInstance, game.isInInstance and "party" or "none"
end

function _G.UnitExists()
    return game.target ~= nil
end

function _G.UnitIsDeadOrGhost()
    return game.target.isDead == true
end

function _G.UnitCanAttack()
    return game.target.canAttack
end

--------------------------------------------------------------------------------
-- The suggestion
--------------------------------------------------------------------------------

_G.C_AssistedCombat = {
    GetNextCastSpell = function()
        return game.suggestion
    end,
    IsAvailable = function()
        return game.unavailableReason == nil, game.unavailableReason or ""
    end,
    GetActionSpell = function()
        return game.ASSISTANT_SPELL
    end,
}

_G.C_Spell = {
    -- The icon of a secret spell is secret too.
    GetSpellTexture = function(spell)
        return _G.issecretvalue(spell) and game.newSecret() or "icon of " .. spell
    end,
    GetSpellCooldownDuration = function()
        game.cooldownReads = game.cooldownReads + 1
        return game.cooldown
    end,
    IsSpellInRange = function()
        return game.isInRange
    end,
    IsSpellUsable = function()
        return game.isUsable, game.lacksPower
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
