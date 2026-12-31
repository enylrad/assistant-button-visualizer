--[[----------------------------------------------------------------------------
    Undoing: what each step takes back, and what counts as one.
------------------------------------------------------------------------------]]

local suite = ...
local test, equal, game = suite.test, suite.equal, suite.game

--- Lets enough time pass for the next change to be another step.
local function Rest()
    game.time = game.time + 1
end

test("each change is taken back, the last one first", function()
    local ns = suite.login()
    ns.Database:Set("shape", "circle")
    Rest()
    ns.Database:Set("glow", false)
    ns.Database:Undo()
    equal({ ns.settings.glow, ns.settings.shape, ns.Database:CanUndo() }, { true, "circle", true })
    ns.Database:Undo()
    equal({ ns.settings.shape, ns.Database:CanUndo() }, { "square", false })
end)

test("a slider that is dragged is one step, and dragging it again is another", function()
    local ns = suite.login()
    for size = 65, 90 do
        game.time = game.time + 0.1
        ns.Database:Set("size", size)
    end
    Rest()
    ns.Database:Set("size", 100)
    ns.Database:Undo()
    equal(ns.settings.size, 90)
    ns.Database:Undo()
    equal(ns.settings.size, 64)
end)

test("a style is one step", function()
    local ns = suite.login()
    ns.Styles.Apply("LARGE")
    ns.Database:Undo()
    equal({ ns.Styles.Find(ns.settings), ns.Database:CanUndo() }, { "CLASSIC", false })
end)

test("starting again is taken back, also the place of the button", function()
    local ns = suite.login({ schema = 3, profiles = { Default = { x = 40, size = 90 } } })
    ns.Database:ResetProfile()
    equal({ ns.settings.x, ns.settings.size }, { 0, 64 })
    ns.Database:Undo()
    equal({ ns.settings.x, ns.settings.size }, { 40, 90 })
end)

test("the defaults leave the button where it is, and what changes nothing is no step", function()
    local ns = suite.login({ schema = 3, profiles = { Default = { x = 40, size = 90 } } })
    ns.Database:RestoreDefaults()
    equal({ ns.settings.x, ns.settings.size }, { 40, 64 })
    ns.Database:Undo()
    ns.Database:Set("size", 64)
    ns.Database:Undo()
    ns.Database:Replace(ns.settings)
    equal(ns.Database:CanUndo(), false)
end)

test("moving the button by hand is not taken back with something older", function()
    local ns = suite.login()
    ns.Database:Set("size", 90)
    ns.settings.x = 40
    ns.Database:Undo()
    equal({ ns.settings.x, ns.settings.size }, { 40, 64 })
end)

test("what was done to a profile is not undone in another", function()
    local ns = suite.login()
    ns.Database:Set("size", 90)
    ns.Database:SetMode("character")
    equal(ns.Database:CanUndo(), false)
    ns.Database:Undo()
    equal(ns.settings.size, 90)
end)

test("only the last forty changes are kept", function()
    local ns = suite.login()
    for size = 1, 50 do
        Rest()
        ns.Database:Set("size", 64 + size)
    end
    while ns.Database:CanUndo() do
        ns.Database:Undo()
    end
    equal(ns.settings.size, 74)
end)
