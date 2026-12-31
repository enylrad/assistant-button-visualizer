--[[----------------------------------------------------------------------------
    The window of the options: what it says of each situation, what its pictures
    and its numbers change, and how it opens and closes. How it looks is only
    seen in the game.
------------------------------------------------------------------------------]]

local suite = ...
local test, equal = suite.test, suite.equal

--- Logs in with these settings and opens the window, as a player who types the command.
local function Open(settings)
    local interface = suite.useInterface()
    local ns = suite.login({ schema = 3, profiles = { Default = settings or {} } })
    _G.SlashCmdList.ASSISTANTBUTTONVISUALIZER("")
    return interface, ns
end

test("the command opens it, and Escape closes it", function()
    local interface = Open()
    equal(interface.reads("Try a situation"), true)
    interface.pressEscape()
    equal(interface.reads("Try a situation"), false)
end)

test("it says how much of the button is seen in each situation, or why it is not", function()
    local interface = Open({ visibility = "HOSTILE", hideMounted = true, alphaCombat = 0.9, alphaOutOfCombat = 0.4 })
    equal(interface.reads("Seen at 90%."), true, "it starts in combat")
    interface.press("With an enemy")
    equal(interface.reads("Seen at 40%."), true)
    interface.press("At rest")
    equal(interface.reads("Hidden: you have no hostile target."), true)
    interface.press("Mounted")
    equal(interface.reads("Hidden: you are mounted."), true)
end)

test("what is changed in the page of the game is seen in the window", function()
    local interface = Open()
    interface.press("At rest")
    interface.choose("Show the button", "In combat")
    equal(interface.reads("Hidden: you are not in combat."), true)
end)

test("in combat the made-up spell changes, with its flash for who wants it", function()
    local interface, ns = Open()
    interface.wait(2)
    equal(interface.pulses, 1)
    ns.settings.glow = false
    interface.wait(2)
    equal(interface.pulses, 1)
    ns.settings.glow = true
    interface.press("Mounted")
    interface.wait(2)
    equal(interface.pulses, 1, "out of combat nothing is suggested anew")
end)

test("it goes away to place the button on the screen", function()
    local interface, ns = Open()
    interface.press("Place it on the screen")
    equal(interface.reads("Try a situation"), false)
    equal(ns.Mover.active, true)
end)

test("it changes its language while it is open", function()
    local interface, ns = Open()
    ns:SetLocale("esES")
    equal(interface.reads("Prueba una situación"), true)
    equal(interface.reads("Se ve al 100 %."), true)
end)

test("a picture gives the button its look, and the page of the game says so", function()
    local interface, ns = Open()
    interface.press("Large")
    equal(ns.Styles.Find(ns.settings), "LARGE")
    interface.press("Circle")
    equal(ns.settings.shape, "circle")
    equal({ interface.readRow("Style"), interface.readRow("Shape") }, { "Style | Custom", "Shape | Circle" })
end)

test("a border that the shape cannot have cannot be chosen, and the window says why", function()
    local interface, ns = Open()
    interface.press("Action button")
    equal(ns.settings.border, "blizzard")
    interface.press("Rounded")
    equal({ interface.canPress("Thin"), interface.canPress("Action button") }, { true, false })
    equal(interface.reads("The action button one only exists for the square shape."), true)
    interface.press("Soft circle")
    equal({ interface.canPress("None"), interface.canPress("Thin") }, { false, false })
    interface.press("Square")
    equal(ns.settings.border, "blizzard", "the one of the square comes back with it")
end)

test("moving an opacity shows the button where it is used", function()
    local interface, ns = Open()
    interface.slide("Size", 80)
    equal(ns.settings.size, 80)
    interface.press("Mounted")
    interface.slide("In combat", 0.70000001192093)
    equal(ns.settings.alphaCombat, 0.7)
    equal(interface.reads("Seen at 70%."), true)
end)
