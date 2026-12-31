local suite = ...
local test, equal, game = suite.test, suite.equal, suite.game

local BRUNA = "Bruna-Sanguino"

--- Logs in with these settings in the shared profile, and with other profiles beside it.
local function Start(settings, others)
    local profiles = others or {}
    profiles.Default = settings or {}
    local interface = suite.useInterface()
    return interface, suite.login({ schema = 3, profiles = profiles })
end

test("the page says what each option is, with the look first and the profiles last", function()
    equal(Start().readPage(), {
        "Look",
        "Style | Classic",
        "Size | 64",
        "Shape | Square",
        "Border | Thin",
        "Crop the icon | yes",
        "Opacity in combat | 100%",
        "Opacity at rest | 60%",
        "Fade time | 0.2 s",
        "Signals on the icon",
        "Flash on change | yes",
        "Color by usability | yes",
        "Cooldown sweep | no",
        "When it shows",
        "Show the button | Always",
        "Hide while mounted | no",
        "Hide if no suggestion | yes",
        "Position",
        "Move the button | Move",
        "[Center of the screen | Center]",
        "Active profile: Shared",
        "Use a profile | Shared by all",
        "[Copy from another | Pick a profile]",
        "Start over | Reset",
        "[Delete a profile | Pick a profile]",
        "Language",
        "Addon language | Game language",
    })
end)

test("what is chosen is saved, and the button hears it", function()
    local interface, ns = Start()
    local changes = 0
    ns:RegisterMessage(ns.MESSAGES.SETTINGS_CHANGED, function()
        changes = changes + 1
    end)
    interface.choose("Opacity at rest", 0.30000001192093) -- as a slider of the game gives it
    interface.choose("Shape", "Circle")
    interface.choose("Crop the icon", false)
    equal({ ns.settings.alphaOutOfCombat, ns.settings.shape, ns.settings.cropIcon }, { 0.3, "circle", false })
    equal(changes, 3)
    interface.choose("Shape", "Circle")
    equal(changes, 3, "the same again changes nothing")
end)

test("a style changes the look at once, and one change by hand makes it custom", function()
    local interface, ns = Start()
    equal(interface.readChoices("Style"), { "Discreet", "Classic", "Large" })
    interface.choose("Style", "Large")
    equal(interface.readRow("Size"), "Size | 96")
    equal(interface.readRow("Shape"), "Shape | Rounded")
    interface.choose("Size", 97)
    equal(interface.readRow("Style"), "Style | Custom")
    interface.choose("Style", "Custom")
    equal(ns.settings.size, 97)
    interface.choose("Style", "Discreet")
    equal(interface.readRow("Border"), "[Border | None]")
    equal(interface.readChoices("Style"), { "Discreet", "Classic", "Large" })
end)

test("each shape has its own borders, and the one of the square comes back with it", function()
    local interface, ns = Start({ border = "blizzard" })
    equal(interface.readChoices("Border"), { "None", "Thin", "Action button" })
    interface.choose("Shape", "Circle")
    equal(interface.readRow("Border"), "Border | Thin")
    equal(interface.readChoices("Border"), { "None", "Thin" })
    interface.choose("Shape", "Soft circle")
    equal(interface.readRow("Border"), "[Border | None]")
    equal(interface.readTip("Border"):match("No effect.*"), "No effect: the soft circle has no border.")
    interface.choose("Shape", "Square")
    equal(interface.readRow("Border"), "Border | Action button")
    equal(ns.settings.border, "blizzard")
end)

test("what does nothing when it only shows in combat is dimmed, until it does", function()
    local interface = Start()
    interface.choose("Show the button", "In combat")
    equal(interface.readRow("Opacity at rest"), "[Opacity at rest | 60%]")
    equal(interface.readRow("Hide while mounted"), "[Hide while mounted | no]")
    interface.choose("Show the button", "Always")
    equal(interface.readRow("Opacity at rest"), "Opacity at rest | 60%")
    equal(interface.readTip("Hide while mounted"), "Only out of combat.")
end)

test("another profile is seen at once in the whole page", function()
    local interface, ns = Start({ size = 40 }, { [BRUNA] = { size = 90, shape = "circle", visibility = "COMBAT" } })
    interface.choose("Use a profile", "Per character")
    local page = interface.readPage()
    equal({ page[3], page[4], page[8], page[21] }, {
        "Size | 90",
        "Shape | Circle",
        "[Opacity at rest | 60%]",
        "Active profile: " .. BRUNA,
    })
    equal(ns.db.profiles.Default.size, 40)
end)

test("copying from another profile asks, and then takes all of it", function()
    local interface, ns = Start({ size = 40 }, { Zoe = { size = 90, x = 12 } })
    equal(interface.readChoices("Copy from another"), { "Pick a profile", "Zoe" })
    interface.choose("Copy from another", "Zoe")
    equal(interface.readWindow(), 'Copy "Zoe" into the active profile? What it has now is lost.')
    equal(interface.readRow("Copy from another"), "Copy from another | Pick a profile", "it can be picked again")
    interface.answer("Cancel")
    equal(ns.settings.size, 40)
    interface.choose("Copy from another", "Zoe")
    interface.answer("Copy")
    equal({ ns.settings.size, ns.settings.x }, { 90, 12 })
    equal(interface.readRow("Size"), "Size | 90")
end)

test("starting over asks, and then the whole page is as new", function()
    local interface, ns = Start({ size = 40, x = 12 })
    interface.click("Start over")
    equal(interface.readWindow(), 'Reset "Shared"? The button goes back to the center with the default look.')
    equal(ns.settings.size, 40)
    interface.answer("Reset")
    equal({ ns.settings.size, ns.settings.x, interface.readRow("Size") }, { 64, 0, "Size | 64" })
end)

test("deleting a profile asks, and then it is in no list", function()
    local interface, ns = Start({}, { Zoe = {} })
    interface.choose("Delete a profile", "Zoe")
    equal(interface.readWindow(), 'Delete "Zoe"? This cannot be undone.')
    interface.answer("Cancel")
    equal(ns.Database:GetProfileNames(), { "Default", "Zoe" })
    interface.choose("Delete a profile", "Zoe")
    interface.answer("Delete")
    equal(ns.Database:GetProfileNames(), { "Default" })
    equal(interface.readRow("Copy from another"), "[Copy from another | Pick a profile]")
    equal(interface.readTip("Delete a profile"):match("There is.*"), "There is none that can be deleted.")
end)

test("a question about a profile goes away when another one becomes active", function()
    local interface, ns = Start()
    ns.Database:SetMode("spec")
    interface.click("Start over")
    game.specialization = "Arms"
    game.fire("PLAYER_SPECIALIZATION_CHANGED", "player")
    equal(interface.readWindow(), nil)
end)

test("the defaults of the game change neither the place, nor the profile in use, nor the language", function()
    local interface, ns = Start({ size = 40, x = 12, border = "blizzard", shape = "circle" })
    interface.choose("Use a profile", "Per character")
    interface.choose("Addon language", "English")
    interface.setDefaults()
    equal({ ns.settings.size, ns.settings.shape, ns.settings.border }, { 64, "square", "thin" })
    equal({ ns.settings.x, ns.Database:GetMode(), ns.global.locale }, { 12, "character", "enUS" })
end)

test("the button moves with the options closed, and then it can be centered", function()
    local interface, ns = Start()
    ns.OptionsPage:Open()
    interface.click("Move the button")
    equal({ interface.openPage, interface.hasMouse() }, { nil, true })
    interface.drag("CENTER", nil, "CENTER", 80, 40)
    interface.pressEscape()
    equal(interface.hasMouse(), false)
    interface.click("Center of the screen")
    equal({ ns.settings.x, ns.settings.y }, { 0, 0 })
    equal(interface.readRow("Center of the screen"), "[Center of the screen | Center]")
end)

test("in combat the button moves too, with the options open", function()
    local interface, ns = Start()
    ns.OptionsPage:Open()
    interface.setCombat(true)
    interface.click("Move the button")
    equal({ interface.openPage ~= nil, interface.hasMouse() }, { true, true })
end)

test("the page of the addon has what its window has, and one follows the other", function()
    local interface, ns = Start()
    ns.OptionsPage:Open()
    equal({ interface.openPage, interface.reads("Try a situation") }, { "This One!", true })
    interface.press("Circle")
    equal({ ns.settings.shape, interface.readRow("Shape") }, { "circle", "Shape | Circle" })
    ns.Window:Open()
    ns.Database:Set("alphaCombat", 0.7)
    equal(interface.count("Seen at 70%."), 2)
end)

test("from the page the button is placed with the options closed, and the list is one click away", function()
    local interface, ns = Start()
    ns.OptionsPage:Open()
    interface.press("All the options")
    equal({ interface.openPage, interface.reads("Try a situation") }, { "All the options", false })
    ns.OptionsPage:Open()
    interface.press("Place it on the screen")
    equal({ interface.openPage, ns.Mover.active }, { nil, true })
end)

test("in combat the options do not open, and the chat says why", function()
    local interface, ns = Start()
    interface.setCombat(true)
    ns.Window:Open()
    interface.press("All the options")
    _G.SlashCmdList.ASSISTANTBUTTONVISUALIZER("options")
    equal({ interface.openPage, #game.chat }, { nil, 2 })
    equal(game.chat[1]:find("in combat", 1, true) ~= nil, true)
    interface.setCombat(false)
    interface.press("All the options")
    equal(interface.openPage ~= nil, true)
end)

test("another language asks to reload, and no longer when the first one comes back", function()
    game.locale = "enUS"
    local interface = Start()
    interface.choose("Addon language", "English")
    equal(interface.readWindow(), nil, "it is the one that there was")
    interface.choose("Addon language", "Español")
    equal(interface.readWindow():match("recargar"), "recargar")
    equal(suite.relog().OptionsPage.language, "esES")
end)
