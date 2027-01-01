--[[----------------------------------------------------------------------------
    The page of the addon in the options of the game: that it has what the window
    has, and when the game lets it be opened and closed.
------------------------------------------------------------------------------]]

local suite = ...
local test, equal, game = suite.test, suite.equal, suite.game

local function Login()
    local interface = suite.useInterface()
    return interface, suite.login({ schema = 3, profiles = { Default = {} } })
end

local function OpenPage()
    _G.SlashCmdList.ASSISTANTBUTTONVISUALIZER("options")
end

test("the page has what the window has, and one follows the other", function()
    local interface, ns = Login()
    OpenPage()
    equal({ interface.openPage, interface.reads("Try a situation") }, { "This One!", true })
    interface.press("Circle")
    equal(ns.settings.shape, "circle")
    ns.Window:Open()
    ns.Database:Set("alphaCombat", 0.7)
    equal(interface.count("Seen at 70%."), 2)
end)

test("a language chosen in the page is said in the window too, also when it is the same one", function()
    game.locale = "enUS"
    local interface, ns = Login()
    OpenPage()
    interface.chooseIn("Language: As in the game", "English")
    ns.Window:Open()
    equal(interface.canPress("Language: English"), true)
    equal(pcall(interface.canPress, "Language: As in the game"), false)
end)

test("the button is placed with the options closed", function()
    local interface, ns = Login()
    OpenPage()
    interface.press("Place it on the screen")
    equal({ interface.openPage, ns.Mover.active }, { nil, true })
end)

test("in combat the button is placed too, with the options open", function()
    local interface, ns = Login()
    OpenPage()
    interface.setCombat(true)
    interface.press("Place it on the screen")
    equal({ interface.openPage, ns.Mover.active }, { "This One!", true })
end)

test("in combat the options do not open, and the chat says why", function()
    local interface = Login()
    interface.setCombat(true)
    OpenPage()
    equal({ interface.openPage, #game.chat }, { nil, 1 })
    equal(game.chat[1]:find("in combat", 1, true) ~= nil, true)
    interface.setCombat(false)
    OpenPage()
    equal(interface.openPage, "This One!")
end)
