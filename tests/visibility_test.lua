--[[----------------------------------------------------------------------------
    What the window of the options says of each situation that can be tried. The
    one of the character is in button_test.lua.
------------------------------------------------------------------------------]]

local suite = ...
local test, equal = suite.test, suite.equal

--- Returns what hides the button in each situation, in the order that the window lists them.
local function Try(settings)
    local ns = suite.login({ schema = 3, profiles = { Default = settings } })
    local obstacles = {}
    for _, situation in ipairs(ns.Visibility.SITUATIONS) do
        obstacles[situation.name] = ns.Visibility.GetObstacle(ns.settings, situation) or "seen"
    end
    return obstacles
end

test("as it comes, the button is seen in every situation", function()
    equal(Try({}), { CALM = "seen", HOSTILE = "seen", COMBAT = "seen", MOUNTED = "seen", INSTANCE = "seen" })
end)

test("the reason is the choice that is not met", function()
    equal(Try({ visibility = "HOSTILE" }), {
        CALM = "HOSTILE",
        HOSTILE = "seen",
        COMBAT = "seen",
        MOUNTED = "HOSTILE",
        INSTANCE = "HOSTILE",
    })
end)

test("the mount is said before the choice", function()
    equal(Try({ visibility = "INSTANCE", hideMounted = true }).MOUNTED, "MOUNTED")
end)
