--[[----------------------------------------------------------------------------
    The small window beside the button: when it opens and goes away, and what it
    changes. How it looks is only seen in the game.
------------------------------------------------------------------------------]]

local suite = ...
local test, equal, game = suite.test, suite.equal, suite.game

local interface

local function Login(settings)
    interface = suite.useInterface()
    game.suggestion = nil
    return suite.login({ schema = 3, profiles = { Default = settings or {} } })
end

local function Type(command)
    _G.SlashCmdList.ASSISTANTBUTTONVISUALIZER(command)
end

local function IsOpen()
    return interface.reads("Size")
end

test("it opens with the command that moves the button, and Done leaves the button there", function()
    local ns = Login()
    equal(IsOpen(), false)
    Type("move")
    equal(IsOpen(), true)
    interface.press("Done")
    equal({ IsOpen(), ns.Mover.active }, { false, false })
end)

test("Escape takes both away", function()
    Login()
    Type("move")
    interface.pressEscape()
    equal(IsOpen(), false)
end)

test("in Edit Mode it waits until the button is touched, and goes away with another frame", function()
    local ns = Login()
    interface.setEditMode(true)
    equal(IsOpen(), false)
    interface.touch()
    equal(IsOpen(), true)
    equal(pcall(interface.press, "Done"), false, "the game is what finishes")
    _G.EditModeManagerFrame:SelectSystem()
    equal({ IsOpen(), ns.Mover.active }, { false, true })
    interface.touch()
    interface.setEditMode(false)
    equal(IsOpen(), false)
end)

test("it is out of the way while the button is dragged, and comes back beside it", function()
    local ns = Login()
    Type("move")
    equal(ns.Editor.frame.place[1], "LEFT")
    interface.pick("CENTER", nil, "CENTER", 800, 0)
    equal(IsOpen(), false)
    ns.Button.frame.center = { 1760, 540 }
    interface.drag("CENTER", nil, "CENTER", 800, 0)
    equal({ IsOpen(), ns.Editor.frame.place[1] }, { true, "RIGHT" })
end)

test("the shapes and the borders are chosen from pictures that say their name", function()
    local ns = Login()
    Type("move")
    equal(interface.pressPicture("Circle"), true)
    equal(interface.pressPicture("Action button"), false, "a circle cannot have that border")
    interface.wait(1)
    equal(interface.pressPicture("Rounded"), true)
    equal(ns.settings.shape, "rounded")
    interface.press("Undo")
    equal(ns.settings.shape, "circle")
end)

test("the button shows the opacity that is changed, but can always be found", function()
    Login({ alphaCombat = 0.9 })
    Type("move")
    equal(interface.button().alpha, 1)
    interface.slide("In combat", 0.5)
    equal(interface.button().alpha, 0.5)
    interface.slide("At rest", 0)
    equal(interface.button().alpha, 0.2)
    interface.press("Done")
    Type("move")
    equal(interface.button().alpha, 1)
end)

test("the button goes back to the center, and then there is nothing to center", function()
    local ns = Login({ x = 40 })
    Type("move")
    interface.press("Center")
    equal({ ns.settings.x, interface.canPress("Center") }, { 0, false })
end)

test("the rest of the options are in the large window", function()
    local ns = Login()
    Type("move")
    interface.press("More options")
    equal({ interface.reads("Try a situation"), ns.Mover.active }, { true, false })
end)
