--[[----------------------------------------------------------------------------
    The command of the addon, by its two names, and what it answers in the chat.
------------------------------------------------------------------------------]]

local suite = ...
local test, equal, game = suite.test, suite.equal, suite.game

local function Login()
    local interface = suite.useInterface()
    return interface, suite.login({ schema = 3, profiles = { Default = { x = 40 } } })
end

local function Type(rest)
    _G.SlashCmdList.ASSISTANTBUTTONVISUALIZER(rest)
end

test("the command of the versions before works beside the new one", function()
    Login()
    equal({ _G.SLASH_ASSISTANTBUTTONVISUALIZER1, _G.SLASH_ASSISTANTBUTTONVISUALIZER2 }, { "/thisone", "/abv" })
end)

test("the help says the new command in every language, and never the one of before", function()
    local _, ns = Login()
    for locale in pairs(ns.Locales) do
        ns:SetLocale(locale)
        game.chat = {}
        Type("help")
        equal(game.chat[1]:find("This One!", 1, true) ~= nil, true, locale)
        for i = 2, #game.chat do
            equal(game.chat[i]:find("/thisone", 1, true) ~= nil, true, locale)
        end
        for key, text in pairs(ns.Locales[locale]) do
            equal(text:find("/abv", 1, true), nil, locale .. " " .. key)
        end
    end
end)

test("each word after the command does its part", function()
    local interface, ns = Login()
    Type("  Reset ")
    equal({ ns.settings.x, #game.chat }, { 0, 1 })
    Type("options")
    equal(interface.openPage ~= nil, true)
    Type("move")
    equal(ns.Mover.active, true)
    Type("move")
    equal(ns.Mover.active, false)
end)
