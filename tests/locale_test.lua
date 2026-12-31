local suite = ...
local test, equal, game = suite.test, suite.equal, suite.game

--- Loads the addon in a client in that language, with a text that is translated and another one that is not.
local function Load(locale)
    game.locale = locale
    local ns = suite.load()
    ns.Locales.enUS.ONLY_ENGLISH, ns.Locales.enUS.BOTH, ns.Locales.esES.BOTH = "Only English", "Both", "Ambos"
    return ns
end

test("the texts are in the language of the client, and in English what is not translated", function()
    local L = Load("esES").L
    equal({ L.BOTH, L.ONLY_ENGLISH, L.NOBODY_WROTE_THIS }, { "Ambos", "Only English", "NOBODY_WROTE_THIS" })
end)

test("Mexico reads the texts of Spain", function()
    equal(Load("esMX").L.BOTH, "Ambos")
end)

test("each language that the addon speaks can be chosen, and is the one of its client", function()
    local ns = Load("enUS")
    local choices = {}
    for _, choice in ipairs(ns.Options.GLOBAL.locale.choices) do
        choices[choice] = true
    end
    for locale in pairs(ns.Locales) do
        equal(choices[locale], true, locale)
        equal(Load(locale).activeLocale, locale)
    end
end)

test("a language that the addon does not speak is English", function()
    equal(Load("koKR").L.BOTH, "Both")
end)

test("the language that the player chose wins over the one of the game", function()
    game.locale = "esES"
    equal(suite.login({ schema = 2, global = { locale = "enUS" } }).activeLocale, "enUS")
    equal(suite.login({ schema = 2, global = { locale = "auto" } }).activeLocale, "esES")
end)

test("another language is seen at once, and the rest of the addon hears it only if it changed", function()
    local ns = Load("enUS")
    local heard = {}
    ns:RegisterMessage(ns.MESSAGES.LOCALE_CHANGED, function(_, locale)
        heard[#heard + 1] = locale
    end)
    ns:SetLocale("esES")
    ns:SetLocale("esES")
    equal(ns.L.BOTH, "Ambos")
    equal(heard, { "esES" })
end)
