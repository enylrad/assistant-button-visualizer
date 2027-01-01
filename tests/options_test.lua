local suite = ...
local test, equal = suite.test, suite.equal

--- Calls `visit` with each option of the addon, and its name.
local function EachOption(ns, visit)
    for _, group in ipairs({ "PROFILE", "CHARACTER", "GLOBAL" }) do
        for name, option in pairs(ns.Options[group]) do
            visit(option, group .. "." .. name)
        end
    end
end

--- What the addon makes of a value that was saved for an option of the profile.
local function Corrected(name, value)
    local ns = suite.load()
    return ns.Options.Correct(ns.Options.PROFILE, { [name] = value })[name]
end

test("the default of each option is one that it can have", function()
    local ns = suite.load()
    for _, group in ipairs({ "PROFILE", "CHARACTER", "GLOBAL" }) do
        for name, value in pairs(ns.Options.Correct(ns.Options[group], {})) do
            local option = ns.Options[group][name]
            equal(value, option.default, name)
            equal(ns.Options.Correct(ns.Options[group], { [name] = value })[name], value, name)
        end
    end
end)

test("each choice has its text in every language", function()
    local ns = suite.load()
    EachOption(ns, function(option, name)
        for _, choice in ipairs(option.choices or {}) do
            for language, texts in pairs(ns.Locales) do
                equal(type(texts[option.textPrefix .. choice]), "string", name .. " = " .. choice .. " in " .. language)
            end
        end
    end)
end)

test("the player can choose every language that the addon speaks, and no other", function()
    local ns = suite.load()
    local choices = { auto = true }
    for language in pairs(ns.Locales) do
        choices[language] = true
    end
    local listed = {}
    for _, choice in ipairs(ns.Options.GLOBAL.locale.choices) do
        listed[choice] = true
    end
    equal(listed, choices)
end)

test("a number stays inside its limits, and one without them can be any", function()
    equal(Corrected("size", 15), 16)
    equal(Corrected("size", 129), 128)
    equal(Corrected("size", 40.7), 40, "in whole pixels")
    equal(Corrected("alphaCombat", 0), 0.1)
    equal(Corrected("alphaOutOfCombat", 0), 0)
    equal(Corrected("x", -5000.5), -5000.5)
end)

test("what is of another kind takes the default", function()
    equal(Corrected("size", "big"), 64)
    equal(Corrected("y", {}), 0)
    equal(Corrected("hideWithoutSuggestion", "no"), true)
    equal(Corrected("hideWithoutSuggestion", false), false, "no is an answer, and not a lack of one")
    equal(Corrected("shape", 3), "square")
    equal(Corrected("shape", "star"), "square")
end)

test("what is yes or no has its name and its help in every language, and what is slid its name", function()
    local ns = suite.load()
    EachOption(ns, function(option, path)
        local name = path:match("%.(.+)")
        local prefixes = type(option.default) == "boolean" and { "OPTION_", "TIP_" } or option.min and { "SLIDER_" }
        for language, texts in pairs(ns.Locales) do
            for _, prefix in ipairs(prefixes or {}) do
                equal(type(texts[prefix .. name]), "string", prefix .. name .. " in " .. language)
            end
        end
    end)
end)

test("a border that the shape cannot have is the closest one", function()
    local GetBorder = suite.load().Options.GetBorder
    equal(GetBorder({ shape = "square", border = "blizzard" }), "blizzard")
    equal(GetBorder({ shape = "circle", border = "blizzard" }), "thin")
    equal(GetBorder({ shape = "rounded", border = "none" }), "none")
    equal(GetBorder({ shape = "soft", border = "thin" }), "none")
end)

test("a language that is not one of the choices goes back to the one of the game", function()
    suite.game.locale = "esES"
    local ns = suite.login({ schema = 2, global = { locale = "xxXX" } })
    equal({ ns.global.locale, ns.activeLocale }, { "auto", "esES" })
end)
