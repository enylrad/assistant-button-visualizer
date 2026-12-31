--[[----------------------------------------------------------------------------
    AssistantButtonVisualizer - Client
    The only place that asks the game something: the settings of the client,
    the character, its target, the suggestion, the spells and the action slots.

    In combat the game may answer with secret values. They can be handed to a
    widget or to another function of the game, but comparing or testing one is
    an error. What may be secret says so here; the rest is safe to use.
------------------------------------------------------------------------------]]

local _, ns = ...

local Client = {}
ns.Client = Client

-- The Assistant Button itself, for when the game does not say which spell it is.
local ASSISTANT_SPELL = 1229376

--- Returns true when the game hides the value from addon code.
function Client.IsSecret(value)
    return issecretvalue(value)
end

--- Returns the language of the game, such as "esES".
function Client.GetLocale()
    return GetLocale()
end

--- Returns a time in seconds, the same for everything that happens in one frame of the screen.
function Client.GetTime()
    return GetTime()
end

--- Returns how many seconds the game waits between two suggestions, or nil if
--- its setting is not a number.
function Client.GetSuggestionInterval()
    return tonumber(GetCVar("assistedCombatIconUpdateRate") or "")
end

--------------------------------------------------------------------------------
-- Character
--------------------------------------------------------------------------------

--- Returns true while the player fights.
function Client.IsInCombat()
    return UnitAffectingCombat("player")
end

--- Returns true while combat restrictions apply to protected actions.
function Client.InCombatLockdown()
    return InCombatLockdown()
end

--- Returns a key that identifies the character: "Name-Realm".
function Client.GetCharacterKey()
    return UnitName("player") .. "-" .. GetRealmName()
end

--- Returns the name of the active specialization, its number when it has no
--- name, or nil for a character without one.
function Client.GetSpecName()
    local index = C_SpecializationInfo.GetSpecialization()
    if not index then
        return nil
    end
    local _, name = C_SpecializationInfo.GetSpecializationInfo(index)
    if name and name ~= "" then
        return name
    end
    return tostring(index)
end

function Client.IsMounted()
    return IsMounted()
end

function Client.IsInInstance()
    return (IsInInstance())
end

--- Returns true when the player targets something alive that can be attacked.
function Client.HasHostileTarget()
    if not UnitExists("target") or UnitIsDeadOrGhost("target") then
        return false
    end
    local canAttack = UnitCanAttack("player", "target")
    return not Client.IsSecret(canAttack) and canAttack
end

--------------------------------------------------------------------------------
-- Suggestion
--------------------------------------------------------------------------------

--- Calls a function of the game that is asked about ten times per second in
--- combat, where an error would repeat just as often. Returns its first two
--- answers, or nothing if it failed.
local function Ask(read, ...)
    local ok, first, second = pcall(read, ...)
    if ok then
        return first, second
    end
end

--- Returns the spell the assisted combat system suggests casting next, or nil.
--- It may be secret.
function Client.GetNextCastSpell()
    local checkForVisibleButton = false
    return (Ask(C_AssistedCombat.GetNextCastSpell, checkForVisibleButton))
end

--- Returns why the game has no suggestions for this character, as the game writes it, or nil if it has them. The text
--- can be empty.
function Client.GetUnavailableReason()
    local isAvailable, reason = Ask(C_AssistedCombat.IsAvailable)
    if isAvailable == false then
        return reason or ""
    end
    return nil
end

--- Returns the id of the Assistant Button spell itself.
function Client.GetAssistantSpell()
    local spellID = C_AssistedCombat.GetActionSpell()
    if Client.IsSecret(spellID) or not spellID then
        return ASSISTANT_SPELL
    end
    return spellID
end

--- Returns the icon of a spell. It may be secret.
function Client.GetSpellTexture(spellID)
    return (Ask(C_Spell.GetSpellTexture, spellID))
end

--- Returns true, false or nil (no range to check) for a spell on the target.
--- Secret values are reported as nil, so the button is never tinted wrongly.
function Client.IsSpellInRange(spellID)
    local inRange = Ask(C_Spell.IsSpellInRange, spellID, "target")
    if Client.IsSecret(inRange) then
        return nil
    end
    return inRange
end

--- Returns usable, notEnoughPower for a spell. Unknown or secret values are
--- reported as usable.
function Client.IsSpellUsable(spellID)
    local usable, noPower = Ask(C_Spell.IsSpellUsable, spellID)
    if Client.IsSecret(usable) or Client.IsSecret(noPower) or usable == nil then
        return true, false
    end
    return usable, noPower
end

--- Returns how long the spell takes to be ready, the global cooldown included, or nil. It is an object of the game that
--- only a widget reads: this way it also works in combat, where the numbers are secret.
function Client.GetSpellCooldown(spellID)
    return (Ask(C_Spell.GetSpellCooldownDuration, spellID))
end

--------------------------------------------------------------------------------
-- Action slots (only used to clean up the slot of 1.x)
--------------------------------------------------------------------------------

--- Returns the type and id of what an action slot holds ("spell", 1229376).
function Client.GetActionInfo(slot)
    return GetActionInfo(slot)
end

--- Empties an action slot. Must not be called in combat.
function Client.ClearAction(slot)
    PickupAction(slot)
    ClearCursor()
end
