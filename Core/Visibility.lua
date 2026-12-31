--[[----------------------------------------------------------------------------
    AssistantButtonVisualizer - Visibility
    When the options let the button be seen, and how much of it. The situation
    of the character comes from outside: the button gives the one there is, and
    the window of the options one that the player wants to try.
------------------------------------------------------------------------------]]

local _, ns = ...

local Visibility = {}
ns.Visibility = Visibility

-- The ones that can be tried, as the window lists them.
Visibility.SITUATIONS = {
    { name = "CALM" },
    { name = "HOSTILE", hasHostileTarget = true },
    { name = "COMBAT", inCombat = true, hasHostileTarget = true },
    { name = "MOUNTED", isMounted = true },
    { name = "INSTANCE", isInInstance = true },
}

-- What each choice of the option asks of the situation.
local NEEDS = { COMBAT = "inCombat", HOSTILE = "hasHostileTarget", INSTANCE = "isInInstance" }

--- Returns what hides the button: "MOUNTED", or the choice that is not met. Returns nil if nothing does.
function Visibility.GetObstacle(settings, situation)
    if settings.hideMounted and situation.isMounted and not situation.inCombat then
        return "MOUNTED"
    end
    local need = NEEDS[settings.visibility]
    if need and not situation[need] then
        return settings.visibility
    end
end

function Visibility.GetAlpha(settings, situation)
    return situation.inCombat and settings.alphaCombat or settings.alphaOutOfCombat
end
