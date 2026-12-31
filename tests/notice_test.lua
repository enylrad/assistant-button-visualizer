--[[----------------------------------------------------------------------------
    What the player is told when the game has no suggestions for the character:
    in the page of the options, in the window and beside the button, never in the
    chat.
------------------------------------------------------------------------------]]

local suite = ...
local test, equal, game = suite.test, suite.equal, suite.game

local REASON = "too young"
local NOTICE = "|cffffb070No suggestions: " .. REASON .. "|r"

local function Login()
    local interface = suite.useInterface()
    return interface, suite.login({ schema = 3, profiles = { Default = {} } })
end

local function Type(command)
    _G.SlashCmdList.ASSISTANTBUTTONVISUALIZER(command)
end

test("the reason of the game is the first thing that the page says, whole under the mouse", function()
    game.unavailableReason = REASON
    local interface = Login()
    equal({ interface.readPage()[1], interface.readPage()[2] }, { NOTICE, "Look" })
    equal(interface.readTip("No suggestions"), REASON)
end)

test("the window and the one beside the button say it too, and the chat does not", function()
    game.unavailableReason = REASON
    local interface = Login()
    Type("")
    equal(interface.reads(NOTICE), true)
    interface.pressEscape()
    equal(interface.reads(NOTICE), false)
    Type("move")
    equal(interface.reads(NOTICE), true)
    equal(#game.chat, 0)
end)

test("it goes away with a specialization that has suggestions", function()
    game.unavailableReason = REASON
    local interface = Login()
    Type("move")
    game.unavailableReason = nil
    game.fire("PLAYER_SPECIALIZATION_CHANGED", "player")
    equal(interface.reads(NOTICE), false)
end)

test("a game that gives no reason is not left as an empty line", function()
    game.unavailableReason = ""
    local _, ns = Login()
    equal(ns.Assist:GetObstacle(), "the game does not say why.")
end)

test("nothing is said while there are suggestions, or there could be", function()
    local interface, ns = Login()
    equal({ ns.Assist:GetObstacle() == nil, interface.readPage()[1] }, { true, "Look" }, "there is none right now")
    game.unavailableReason = REASON
    for _, suggestion in ipairs({ 23881, game.newSecret() }) do
        game.suggestion = suggestion
        equal(ns.Assist:GetObstacle(), nil)
    end
end)
