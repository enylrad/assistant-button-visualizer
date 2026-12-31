--[[----------------------------------------------------------------------------
    What a test file receives: how to declare a test, load the addon into the
    fake game and compare a result. tests/run.test.mjs runs it, in a new Lua for
    each test, so no test sees what another one left behind.
------------------------------------------------------------------------------]]

local ADDON_NAME = "AssistantButtonVisualizer"
local BUTTON_FILE = "UI/Button.lua"

local readSource, addonFiles = ...
local traceback = debug.traceback

local function LoadFile(path, ...)
    return assert(loadstring(readSource(path), "@" .. path))(...)
end

local suite = { game = LoadFile("tests/game.lua") }

local hasInterface = false
local tests = {}

function suite.test(name, run)
    tests[#tests + 1] = { name = name, run = run }
end

--------------------------------------------------------------------------------
-- The addon
--------------------------------------------------------------------------------

--- Gives the game a made-up interface, and loads the button from then on. Returns it, see tests/widgets.lua.
function suite.useInterface()
    hasInterface = true
    return LoadFile("tests/widgets.lua", suite.game)
end

--- Starts the game and loads the addon as it does. Of UI/ it loads only the button, and only if the test uses the
--- interface. Returns the namespace.
function suite.load()
    suite.game.restart()
    local ns = {}
    for path in addonFiles:gmatch("[^\n]+") do
        if not path:match("^UI/") or hasInterface and path == BUTTON_FILE then
            LoadFile(path, ADDON_NAME, ns)
        end
    end
    return ns
end

--- Loads the addon and logs a character in, with `saved` as the saved variables. With the ones that there are now, it
--- is a /reload. Returns the namespace.
function suite.login(saved)
    _G.AssistantButtonVisualizerDB = saved
    local ns = suite.load()
    suite.game.fire("ADDON_LOADED", ADDON_NAME)
    suite.game.fire("PLAYER_LOGIN")
    return ns
end

--- Logs in again, as the character that `game` has now, with what the addon saved.
function suite.relog()
    return suite.login(_G.AssistantButtonVisualizerDB)
end

--------------------------------------------------------------------------------
-- Comparing
--------------------------------------------------------------------------------

local function Describe(value)
    if type(value) == "string" then
        return ("%q"):format(value)
    elseif type(value) ~= "table" then
        return tostring(value)
    end
    local parts = {}
    for key, item in pairs(value) do
        parts[#parts + 1] = tostring(key) .. " = " .. Describe(item)
    end
    table.sort(parts)
    return "{ " .. table.concat(parts, ", ") .. " }"
end

local function IsSame(actual, expected)
    if type(actual) ~= "table" or type(expected) ~= "table" then
        return actual == expected
    end
    for key, value in pairs(expected) do
        if not IsSame(actual[key], value) then
            return false
        end
    end
    for key in pairs(actual) do
        if expected[key] == nil then
            return false
        end
    end
    return true
end

--- Fails the test unless both values are the same. Tables are compared by what they hold.
function suite.equal(actual, expected, what)
    if not IsSame(actual, expected) then
        local label = what and what .. ": " or ""
        error(("%sexpected %s, got %s"):format(label, Describe(expected), Describe(actual)), 2)
    end
end

--------------------------------------------------------------------------------
-- Running
--------------------------------------------------------------------------------

local runner = {}

--- Reads a test file and returns the names of its tests, one per line.
function runner.open(path)
    LoadFile(path, suite)
    local names = {}
    for i, test in ipairs(tests) do
        names[i] = test.name
    end
    return table.concat(names, "\n")
end

--- Runs one test. Returns nil, or what failed and where.
function runner.run(position)
    local ok, problem = xpcall(tests[position].run, traceback)
    return not ok and problem or nil
end

return runner
