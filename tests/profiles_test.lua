local suite = ...
local test, equal, game = suite.test, suite.equal, suite.game

local function Login(name)
    game.name = name
    return suite.relog()
end

test("a new player gets one profile, shared by every character", function()
    local ns = suite.login()
    equal(ns.Database:GetMode(), "account")
    equal(ns.Database.activeProfile, "Default")
    equal(ns.settings, {
        point = "CENTER",
        relativePoint = "CENTER",
        x = 0,
        y = 0,
        size = 64,
        visibility = "ALWAYS",
        hideMounted = false,
        hideWithoutSuggestion = true,
        alphaCombat = 1,
        alphaOutOfCombat = 0.6,
        fade = 0.2,
        shape = "square",
        border = "thin",
        cropIcon = true,
        glow = true,
        colorByState = true,
        sweep = false,
    })
end)

test("what the player changed is there after logging in again, also with another character", function()
    suite.login().settings.size = 40
    equal(Login("Bruna").settings.size, 40)
    equal(Login("Teodora").settings.size, 40)
end)

test("a profile of its own starts with the look that the character had, and changes apart", function()
    local ns = suite.login()
    ns.settings.size = 40
    ns.Database:SetMode("character")
    equal(ns.Database.activeProfile, "Bruna-Sanguino")
    equal(ns.settings.size, 40)
    ns.settings.size = 90

    equal(Login("Teodora").settings.size, 40)
    equal(Login("Bruna").settings.size, 90)
end)

test("two characters with the same name in different realms do not share a profile", function()
    suite.login().Database:SetMode("character")
    game.realm = "Tyrande"
    local ns = suite.relog()
    ns.Database:SetMode("character")
    equal(ns.Database.activeProfile, "Bruna-Tyrande")
end)

test("a profile for each specialization follows the player when they change it", function()
    local ns = suite.login()
    ns.Database:SetMode("spec")
    equal(ns.Database.activeProfile, "Bruna-Sanguino - Fury")
    ns.settings.size = 30

    game.specialization = "Arms"
    game.fire("PLAYER_SPECIALIZATION_CHANGED", "player")
    equal(ns.Database.activeProfile, "Bruna-Sanguino - Arms")
    ns.settings.size = 100

    game.specialization = "Fury"
    game.fire("PLAYER_SPECIALIZATION_CHANGED", "player")
    equal(ns.settings.size, 30)
end)

test("the change of specialization of somebody else changes nothing", function()
    local ns = suite.login()
    ns.Database:SetMode("spec")
    game.specialization = "Arms"
    game.fire("PLAYER_SPECIALIZATION_CHANGED", "party1")
    equal(ns.Database.activeProfile, "Bruna-Sanguino - Fury")
end)

test("a character without a specialization uses its own profile", function()
    game.specialization = nil
    local ns = suite.login()
    ns.Database:SetMode("spec")
    equal(ns.Database.activeProfile, "Bruna-Sanguino")
end)

test("a way of choosing the profile that does not exist is not taken", function()
    local ns = suite.login()
    ns.Database:SetMode("guild")
    equal(ns.Database:GetMode(), "account")
end)

test("copying a profile takes everything from it, and then they change apart", function()
    local ns = suite.login()
    ns.settings.shape, ns.settings.x = "circle", 120
    ns.Database:SetMode("character")
    ns.settings.shape, ns.settings.x = "soft", -50

    ns.Database:CopyFrom("Default")
    equal({ ns.settings.shape, ns.settings.x }, { "circle", 120 })
    ns.settings.shape = "rounded"
    equal(ns.db.profiles.Default.shape, "circle")
end)

test("copying a profile that does not exist, or the active one, loses nothing", function()
    local ns = suite.login()
    ns.settings.size = 40
    ns.Database:CopyFrom("Nobody")
    ns.Database:CopyFrom("Default")
    equal(ns.settings.size, 40)
end)

test("resetting changes only the active profile", function()
    local ns = suite.login()
    ns.settings.size = 40
    ns.Database:SetMode("character")
    ns.Database:ResetProfile()
    equal(ns.settings.size, 64)
    equal(ns.db.profiles.Default.size, 40)
end)

test("neither the active profile nor the shared one can be deleted, nor one that does not exist", function()
    local ns = suite.login({ schema = 3, profiles = { Zoe = {}, Ana = {} } })
    ns.Database:SetMode("character")
    equal(ns.Database:GetDeletableProfiles(), { "Ana", "Zoe" })
    for _, name in ipairs({ "Bruna-Sanguino", "Default", "Nobody", "Ana" }) do
        ns.Database:DeleteProfile(name)
    end
    equal(ns.Database:GetProfileNames(), { "Bruna-Sanguino", "Default", "Zoe" })
end)

test("a character whose profile was deleted starts from the shared one", function()
    Login("Zoe").Database:SetMode("character")
    local ns = Login("Bruna")
    ns.settings.size = 40
    ns.Database:DeleteProfile("Zoe-Sanguino")
    ns = Login("Zoe")
    equal({ ns.Database.activeProfile, ns.settings.size }, { "Zoe-Sanguino", 40 })
end)

test("centering the button keeps its look", function()
    local ns = suite.login()
    ns.settings.point, ns.settings.x, ns.settings.y, ns.settings.size = "TOPLEFT", 300, -20, 40
    ns.Database:ResetPosition()
    equal({ ns.settings.point, ns.settings.x, ns.settings.y, ns.settings.size }, { "CENTER", 0, 0, 40 })
end)

test("the rest of the addon hears that the profile is another one, and not when it is the same", function()
    local ns = suite.login()
    local heard = {}
    ns:RegisterMessage(ns.MESSAGES.PROFILE_CHANGED, function(_, name)
        heard[#heard + 1] = name
    end)
    ns.Database:Refresh()
    ns.Database:SetMode("character")
    ns.Database:ResetProfile()
    equal(heard, { "Bruna-Sanguino", "Bruna-Sanguino" })
end)

test("the profiles are listed by name", function()
    local ns = suite.login({ schema = 2, profiles = { Zoe = {}, Ana = {} } })
    equal(ns.Database:GetProfileNames(), { "Ana", "Default", "Zoe" })
end)
