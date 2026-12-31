--[[----------------------------------------------------------------------------
    The ready-made looks: what each one changes, what it leaves alone, and
    which one the button has.
------------------------------------------------------------------------------]]

local suite = ...
local test, equal = suite.test, suite.equal

test("the button comes with the classic one", function()
    local ns = suite.login()
    equal(ns.Styles.Find(ns.settings), "CLASSIC")
end)

test("each one is recognized after choosing it", function()
    local ns = suite.login()
    for _, name in ipairs({ "DISCREET", "LARGE", "CLASSIC" }) do
        ns.Styles.Apply(name)
        equal(ns.Styles.Find(suite.relog().settings), name)
    end
end)

test("a button that was changed by hand has none", function()
    local ns = suite.login()
    ns.settings.size = 65
    equal(ns.Styles.Find(ns.settings), nil)
end)

test("the soft circle has no border, whatever was saved", function()
    local ns = suite.login()
    ns.Styles.Apply("DISCREET")
    ns.settings.border = "blizzard"
    equal(ns.Styles.Find(ns.settings), "DISCREET")
end)

test("it leaves alone the place, when the button is seen, and how much of it out of combat", function()
    local ns = suite.login()
    local settings = ns.settings
    settings.x, settings.y, settings.visibility = 120, -80, "HOSTILE"
    settings.alphaOutOfCombat, settings.hideMounted, settings.fade = 0, true, 0.5
    ns.Styles.Apply("LARGE")
    equal({ settings.x, settings.y, settings.visibility }, { 120, -80, "HOSTILE" })
    equal({ settings.alphaOutOfCombat, settings.hideMounted, settings.fade }, { 0, true, 0.5 })
end)

test("the button is told, once", function()
    local ns = suite.login()
    local count = 0
    ns:RegisterMessage(ns.MESSAGES.SETTINGS_CHANGED, function()
        count = count + 1
    end)
    ns.Styles.Apply("LARGE")
    equal(count, 1)
end)

test("its values are ones that the options can have", function()
    local ns = suite.login()
    for _, name in ipairs(ns.Styles.ORDER) do
        ns.Styles.Apply(name)
        local chosen = ns.DeepCopy(ns.settings)
        ns.Options.Correct(ns.Options.PROFILE, ns.settings)
        equal(ns.settings, chosen, name)
    end
end)
