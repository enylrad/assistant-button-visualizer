local suite = ...
local test, equal, game = suite.test, suite.equal, suite.game

local OLD_SLOT = 88 -- where 1.x kept the spell, unless the player chose another one
local OTHER_SPELL = 23881

--- What 1.1.x saved, all at the top of the table.
local function SavedByOldest()
    return {
        point = "CENTER",
        relativePoint = "CENTER",
        x = 192.5,
        y = 118.3,
        locked = true,
        visibility = "COMBAT",
        alpha = 0.3,
        size = 48,
        slot = OLD_SLOT,
    }
end

--- What 1.2.0 saved, with a schema and in a table of its own.
local function SavedByOld()
    local settings = SavedByOldest()
    settings.slot, settings.hideMounted, settings.colorByState, settings.locale = 95, true, false, "esES"
    return { schema = 1, settings = settings }
end

local function AssistantAt(slot)
    game.actions[slot] = { "spell", game.ASSISTANT_SPELL }
end

test("the settings of 1.1 become the shared profile", function()
    local ns = suite.login(SavedByOldest())
    local settings = ns.settings
    equal(ns.Database.activeProfile, "Default")
    equal(
        { settings.x, settings.y, settings.size, settings.locked },
        { 192.5, 118.3, 48 },
        "nothing is locked any more"
    )
    equal(settings.visibility, "COMBAT")
    equal({ settings.alphaCombat, settings.alphaOutOfCombat }, { 0.3, 0.3 }, "one opacity is now two")
    equal(settings.hideWithoutSuggestion, false, "1.x always showed something")
    equal(settings.shape, "square", "what 1.x did not have takes its default")
end)

test("the settings of 1.2 become the shared profile, and the language stays", function()
    local ns = suite.login(SavedByOld())
    equal({ ns.settings.x, ns.settings.hideMounted, ns.settings.colorByState }, { 192.5, true, false })
    equal(ns.global.locale, "esES")
    equal(ns.activeLocale, "esES")
end)

test("nothing of the old shape is left, and the change is done only once", function()
    suite.login(SavedByOldest())
    local db = _G.AssistantButtonVisualizerDB
    equal({ db.settings, db.slot, db.size }, {})
    db.profiles.Default.hideWithoutSuggestion = true
    equal(suite.relog().settings.hideWithoutSuggestion, true)
end)

test("what 2.0 saved stays as it was", function()
    local ns = suite.login({
        schema = 2,
        global = { locale = "auto" },
        profiles = {
            Default = { size = 60, shape = "soft", y = -175, alphaCombat = 0.7, hideWithoutSuggestion = false },
        },
        chars = { ["Bruna-Sanguino"] = { mode = "account" } },
    })
    local settings = ns.settings
    equal({ settings.size, settings.shape, settings.y, settings.alphaCombat }, { 60, "soft", -175, 0.7 })
    equal(settings.hideWithoutSuggestion, false)
    equal(settings.border, "thin", "a setting that was missing takes its default")
end)

test("the lock of 2.0 goes away from every profile, and the rest stays", function()
    local db =
        { schema = 2, profiles = { Default = { locked = true, size = 60 }, Ana = { locked = false }, Zoe = "?" } }
    suite.login(db)
    equal({ db.profiles.Default.locked, db.profiles.Default.size, db.profiles.Ana.locked }, { nil, 60 })
end)

test("each change of the saved data is made once, in order, and only the ones that are missing", function()
    local migrations = suite.load().Database.MIGRATIONS
    local newest = migrations[#migrations].version
    local made = {}
    local function Login(saved)
        _G.AssistantButtonVisualizerDB = saved
        local ns = suite.load()
        for _, version in ipairs({ newest + 1, newest + 2 }) do
            table.insert(ns.Database.MIGRATIONS, {
                version = version,
                run = function(db)
                    equal(db.schema, version - 1)
                    made[#made + 1] = version
                end,
            })
        end
        game.fire("ADDON_LOADED", "AssistantButtonVisualizer")
        return _G.AssistantButtonVisualizerDB
    end
    equal(Login(SavedByOldest()).schema, newest + 2)
    equal(made, { newest + 1, newest + 2 }, "from 1.1")
    made = {}
    local db = Login({ schema = newest + 1 })
    equal(made, { newest + 2 }, "from the one before the last")
    Login(db)
    equal(made, { newest + 2 }, "again")
    made = {}
    equal(Login(nil).schema, newest + 2)
    equal(made, {}, "a new player has nothing to change")
end)

test("what a later version saved is not taken for older", function()
    local ns = suite.login({ schema = 9, profiles = { Default = { size = 60 } } })
    equal(ns.settings.size, 60)
    equal(ns.db.schema, 9)
end)

test("a value out of its limits, or that no longer exists, is corrected", function()
    local ns = suite.login({
        schema = 2,
        profiles = {
            Default = {
                size = 500,
                alphaCombat = 0,
                alphaOutOfCombat = 3,
                fade = "?",
                visibility = "NEVER",
                border = "gold",
                shape = "star",
            },
        },
    })
    local settings = ns.settings
    equal({ settings.size, settings.alphaCombat, settings.alphaOutOfCombat, settings.fade }, { 128, 0.1, 1, 0.2 })
    equal({ settings.visibility, settings.border, settings.shape }, { "ALWAYS", "thin", "square" })
end)

test("damaged data does not stop the addon", function()
    equal(suite.login("?").settings.size, 64)
    local ns = suite.login({ schema = 2, global = "?", profiles = "?", chars = { ["Bruna-Sanguino"] = "?" } })
    equal(ns.settings.size, 64)
    equal(ns.Database:GetMode(), "account")
end)

--------------------------------------------------------------------------------
-- The spell that 1.x left in the action bars
--------------------------------------------------------------------------------

test("the spell that 1.x left in a slot goes away, and the player is told", function()
    AssistantAt(95)
    AssistantAt(OLD_SLOT)
    suite.login(SavedByOld())
    game.runTimers()
    equal(game.actions[95], nil)
    equal(game.actions[OLD_SLOT] ~= nil, true, "it was not the slot of the addon")
    equal(#game.chat, 1)
    equal(game.chat[1]:find("95", 1, true) ~= nil, true)
end)

test("without a slot saved, it is looked for in the one that 1.x used", function()
    AssistantAt(OLD_SLOT)
    suite.login({ size = 48 })
    game.runTimers()
    equal(game.actions[OLD_SLOT], nil)
end)

test("anything else that the player put in that slot stays", function()
    game.actions[OLD_SLOT] = { "spell", OTHER_SPELL }
    suite.login(SavedByOldest())
    game.runTimers()
    equal(game.actions[OLD_SLOT], { "spell", OTHER_SPELL })
    equal(game.chat, {})
end)

test("in combat, the slot waits until it ends", function()
    AssistantAt(OLD_SLOT)
    game.isInCombat = true
    suite.login(SavedByOldest())
    game.runTimers()
    equal(game.actions[OLD_SLOT] ~= nil, true)

    game.isInCombat = false
    game.fire("PLAYER_REGEN_ENABLED")
    equal(game.actions[OLD_SLOT], nil)
end)

test("the action bars of who never had 1.x, or already updated, are not touched", function()
    AssistantAt(OLD_SLOT)
    suite.login()
    game.runTimers()
    suite.login({ schema = 2 })
    game.runTimers()
    equal(game.actions[OLD_SLOT] ~= nil, true)
end)
