local suite = ...
local test, equal, game = suite.test, suite.equal, suite.game

local BLOODTHIRST, RAMPAGE = 23881, 184367
local A_MOMENT = 1 -- more than what the button waits between two looks at the suggestion

local WHITE, RED, BLUE, GRAY = { 1, 1, 1 }, { 0.8, 0.1, 0.1 }, { 0.5, 0.5, 1 }, { 0.4, 0.4, 0.4 }

local interface = suite.useInterface()

--- Logs in with these settings in the shared profile, and a suggestion unless the test took it away.
local function Login(settings)
    return suite.login({ schema = 2, profiles = { Default = settings or {} } })
end

local function IsSeen()
    return interface.button() ~= nil
end

game.suggestion = BLOODTHIRST

--------------------------------------------------------------------------------
-- When it is seen
--------------------------------------------------------------------------------

test("the suggestion is seen, and changes with the one of the game", function()
    Login()
    equal(interface.button().texture, "icon of " .. BLOODTHIRST)
    game.suggestion = RAMPAGE
    interface.wait(A_MOMENT)
    equal(interface.button().texture, "icon of " .. RAMPAGE)
end)

test("only in combat", function()
    Login({ visibility = "COMBAT" })
    equal(IsSeen(), false)
    interface.setCombat(true)
    equal(IsSeen(), true)
    interface.setCombat(false)
    equal(IsSeen(), false)
end)

test("a /reload in the middle of combat still knows that there is one", function()
    game.isInCombat = true
    Login({ visibility = "COMBAT" })
    equal(IsSeen(), true)
end)

test("only with an enemy alive as the target", function()
    Login({ visibility = "HOSTILE" })
    local function Target(target)
        game.target = target
        game.fire("PLAYER_TARGET_CHANGED")
        return IsSeen()
    end
    equal(Target(nil), false, "nobody")
    equal(Target({ canAttack = false }), false, "a friend")
    equal(Target({ canAttack = true }), true, "an enemy")
    equal(Target({ canAttack = true, isDead = true }), false, "a dead enemy")
    equal(Target({ canAttack = game.newSecret() }), false, "the game does not tell")
end)

test("the button goes away when the target dies, and not when somebody else does", function()
    game.target = { canAttack = true }
    Login({ visibility = "HOSTILE" })
    game.target.isDead = true
    game.fire("UNIT_FLAGS", "party1")
    equal(IsSeen(), true)
    game.fire("UNIT_FLAGS", "target")
    equal(IsSeen(), false)
end)

test("only in an instance", function()
    Login({ visibility = "INSTANCE" })
    equal(IsSeen(), false)
    game.isInInstance = true
    game.fire("PLAYER_ENTERING_WORLD")
    equal(IsSeen(), true)
end)

test("hidden while mounted, unless there is combat", function()
    Login({ hideMounted = true })
    game.isMounted = true
    game.fire("PLAYER_MOUNT_DISPLAY_CHANGED")
    equal(IsSeen(), false)
    interface.setCombat(true)
    equal(IsSeen(), true)
end)

test("without a suggestion it hides, and comes back with the next one", function()
    game.suggestion = nil
    Login()
    equal(IsSeen(), false)
    game.suggestion = RAMPAGE
    interface.wait(A_MOMENT)
    equal(IsSeen(), true)
    game.suggestion = nil
    interface.wait(A_MOMENT)
    equal(IsSeen(), false)
end)

test("without a suggestion it stays in gray for who wants it always there", function()
    game.suggestion = nil
    Login({ hideWithoutSuggestion = false })
    equal(interface.button().isGray, true)
end)

--------------------------------------------------------------------------------
-- How it is seen
--------------------------------------------------------------------------------

test("each opacity is used in its moment", function()
    Login({ alphaCombat = 0.9, alphaOutOfCombat = 0.4 })
    equal(interface.button().alpha, 0.4)
    interface.setCombat(true)
    equal(interface.button().alpha, 0.9)
end)

test("the color says why the spell cannot be used", function()
    local ns = Login()
    local function Color(isInRange, isUsable, lacksPower)
        game.isInRange, game.isUsable, game.lacksPower = isInRange, isUsable, lacksPower
        interface.wait(A_MOMENT)
        return interface.button().color
    end
    equal(Color(true, true, false), WHITE, "ready")
    equal(Color(nil, true, false), WHITE, "without a range")
    equal(Color(false, true, false), RED, "too far")
    equal(Color(true, false, true), BLUE, "without power")
    equal(Color(true, false, false), GRAY, "not usable")
    ns.settings.colorByState = false
    equal(Color(false, false, true), WHITE, "for who does not want colors")
end)

test("it flashes when the suggestion changes, and only then", function()
    local ns = Login()
    interface.wait(A_MOMENT)
    equal(interface.pulses, 0, "the first one is not a change")
    game.suggestion = RAMPAGE
    interface.wait(A_MOMENT)
    interface.wait(A_MOMENT)
    equal(interface.pulses, 1)
    ns.settings.glow = false
    game.suggestion = BLOODTHIRST
    interface.wait(A_MOMENT)
    equal(interface.pulses, 1, "for who does not want it")
end)

local function GetSweep()
    return interface.getSweep(_G.AssistantButtonVisualizerFrame)
end

test("the cooldown is drawn for who wants it, and not asked for otherwise", function()
    game.cooldown = { "a while" }
    local ns = Login()
    interface.wait(A_MOMENT)
    equal({ GetSweep() == nil, game.cooldownReads }, { true, 0 })
    ns.Database:Set("sweep", true)
    equal(GetSweep(), game.cooldown)
    ns.Database:Set("sweep", false)
    equal(GetSweep(), nil)
end)

test("the cooldown is asked again when the game says so or the spell is another one, not on each look", function()
    game.cooldown = { "a while" }
    Login({ sweep = true })
    interface.wait(A_MOMENT)
    interface.wait(A_MOMENT)
    equal(game.cooldownReads, 1)
    game.cooldown = { "longer" }
    game.fire("SPELL_UPDATE_COOLDOWN")
    interface.wait(A_MOMENT)
    equal({ GetSweep(), game.cooldownReads }, { game.cooldown, 2 })
    game.suggestion = RAMPAGE
    interface.wait(A_MOMENT)
    equal(game.cooldownReads, 3)
end)

test("without a suggestion, or with a spell that is ready, nothing covers the icon", function()
    game.cooldown = { "a while" }
    Login({ sweep = true, hideWithoutSuggestion = false })
    game.suggestion = nil
    interface.wait(A_MOMENT)
    equal(GetSweep(), nil)
    game.suggestion, game.cooldown = BLOODTHIRST, nil
    interface.wait(A_MOMENT)
    equal(GetSweep(), nil)
end)

test("the cooldown of a spell that the game hides is asked on each look", function()
    game.suggestion, game.cooldown = game.newSecret(), { "a while" }
    Login({ sweep = true })
    game.cooldown = { "longer" }
    interface.wait(A_MOMENT)
    equal(GetSweep(), game.cooldown)
    game.suggestion = nil
    interface.wait(A_MOMENT)
    equal(GetSweep(), nil, "it goes away with the suggestion")
end)

test("a spell that the game hides is drawn, without a flash", function()
    game.suggestion = game.newSecret()
    Login()
    game.suggestion = game.newSecret()
    interface.wait(A_MOMENT)
    equal(_G.issecretvalue(interface.button().texture), true)
    equal(interface.pulses, 0)
end)

test("what the game hides of a spell never colors it", function()
    game.isInRange, game.isUsable, game.lacksPower = game.newSecret(), game.newSecret(), game.newSecret()
    Login()
    equal(interface.button().color, WHITE)
end)

--------------------------------------------------------------------------------
-- Where it is
--------------------------------------------------------------------------------

test("moving it shows it whole, whatever the rules say", function()
    game.suggestion = nil
    local ns = Login({ visibility = "COMBAT", alphaOutOfCombat = 0.2 })
    ns.Button:SetMoving(true)
    equal(interface.button().alpha, 1)
    ns.Button:SetMoving(false)
    equal(IsSeen(), false)
end)

test("clicks go through it, unless it is being moved", function()
    local ns = Login()
    equal(interface.hasMouse(), false)
    ns.Button:SetMoving(true)
    equal(interface.hasMouse(), true)
    ns.Button:SetMoving(false)
    equal(interface.hasMouse(), false)
end)

test("Escape in the middle of a drag leaves it there, and does not carry it on", function()
    local ns = Login()
    ns.Button:SetMoving(true)
    interface.pick("CENTER", nil, "CENTER", 80, 40)
    ns.Button:SetMoving(false)
    equal(interface.isPicked(), false)
    equal({ ns.settings.x, ns.settings.y }, { 80, 40 })
end)

test("the place where the player leaves it is saved", function()
    Login().Button:SetMoving(true)
    interface.drag("TOPLEFT", nil, "BOTTOMLEFT", 300.123, -20.06)
    local settings = suite.relog().settings
    equal({ settings.point, settings.relativePoint, settings.x, settings.y }, { "TOPLEFT", "BOTTOMLEFT", 300.1, -20.1 })
end)

test("with another profile, it goes to the place of that one", function()
    local ns = Login({ x = 50, y = 60 })
    ns.Database:SetMode("character")
    ns.Database:ResetPosition()
    local function Place()
        local _, _, _, x, y = _G.AssistantButtonVisualizerFrame:GetPoint()
        return { x, y }
    end
    equal(Place(), { 0, 0 })
    ns.Database:SetMode("account")
    equal(Place(), { 50, 60 })
end)

test("it looks at the suggestion as often as the player told the game to", function()
    game.settings.assistedCombatIconUpdateRate = "0.5"
    Login()
    game.suggestion = RAMPAGE
    interface.wait(0.3)
    equal(interface.button().texture, "icon of " .. BLOODTHIRST)
    interface.wait(0.3)
    equal(interface.button().texture, "icon of " .. RAMPAGE)
end)
