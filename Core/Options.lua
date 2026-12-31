--[[----------------------------------------------------------------------------
    AssistantButtonVisualizer - Options
    Everything the player can choose, each thing said once: what it is when
    nobody touched it, its limits and its choices. The saved data is corrected
    with this list, and the page of the options is drawn from it.

    An option is one of these, which its default tells apart:
      number  { default, min, max, step, isWhole }; without limits, any will do
      choice  { default, choices, textPrefix }, in the order they are shown.
              The text of each one is textPrefix .. choice
      other   { default }: yes or no, or a text of the game
------------------------------------------------------------------------------]]

local _, ns = ...

local L = ns.L

local Options = {}
ns.Options = Options

--- What each profile holds.
Options.PROFILE = {
    point = { default = "CENTER" },
    relativePoint = { default = "CENTER" },
    x = { default = 0 },
    y = { default = 0 },

    visibility = {
        default = "ALWAYS",
        choices = { "ALWAYS", "COMBAT", "HOSTILE", "INSTANCE" },
        textPrefix = "VISIBILITY_",
    },
    hideMounted = { default = false },
    hideWithoutSuggestion = { default = true },

    size = { default = 64, min = 16, max = 128, step = 1, isWhole = true }, -- pixels
    alphaCombat = { default = 1, min = 0.1, max = 1, step = 0.05 }, -- never invisible in combat
    alphaOutOfCombat = { default = 0.6, min = 0, max = 1, step = 0.05 },
    fade = { default = 0.2, min = 0, max = 1, step = 0.1 }, -- seconds; 0 shows and hides at once
    shape = {
        default = "square",
        choices = { "square", "rounded", "circle", "soft" }, -- soft is a circle that fades out
        textPrefix = "SHAPE_",
    },
    border = {
        default = "thin",
        choices = { "none", "thin", "blizzard" },
        textPrefix = "BORDER_",
    },
    cropIcon = { default = true },
    glow = { default = true }, -- pulse when the suggestion changes
    colorByState = { default = true }, -- tint when out of range or not usable
    sweep = { default = false }, -- darkens the icon and uncovers it until the spell is ready
}

--- What each character has for itself: how its profile is chosen, see Database.
Options.CHARACTER = {
    mode = {
        default = "account",
        choices = { "account", "character", "spec" },
        textPrefix = "PROFILE_MODE_",
    },
}

--- What is the same for the whole account, whatever the profile.
Options.GLOBAL = {
    locale = {
        default = "auto", -- the one of the game
        choices = { "auto", "enUS", "esES", "frFR", "deDE", "ptBR", "itIT" },
        textPrefix = "LOCALE_",
    },
}

-- The frame of the action button only fits a square, and the soft circle fades out, so it has no edge to follow.
local BORDERS_BY_SHAPE = {
    square = Options.PROFILE.border.choices,
    rounded = { "none", "thin" },
    circle = { "none", "thin" },
    soft = { "none" },
}

--- Returns the border that is seen with these settings: the closest one that their shape can have.
function Options.GetBorder(settings)
    local borders = BORDERS_BY_SHAPE[settings.shape]
    return tContains(borders, settings.border) and settings.border or borders[#borders]
end

--- Returns whether the option changes something with these settings.
function Options.HasEffect(name, settings)
    if name == "border" then
        return #BORDERS_BY_SHAPE[settings.shape] > 1
    elseif name == "alphaOutOfCombat" or name == "hideMounted" then
        return settings.visibility ~= "COMBAT"
    end
    return true
end

--- Lists what can be chosen, in the order it is shown, as { value, text }.
function Options.ListChoices(option)
    local list = {}
    for i, choice in ipairs(option.choices) do
        list[i] = { value = choice, text = L[option.textPrefix .. choice] }
    end
    return list
end

--- Lists the borders that the shape can have. The one that is seen stands for the one that is saved, so that a border
--- that this shape cannot have comes back with a shape that can.
function Options.ListBorders(settings)
    local list, seen = {}, Options.GetBorder(settings)
    for i, border in ipairs(BORDERS_BY_SHAPE[settings.shape]) do
        local value = border == seen and settings.border or border
        list[i] = { value = value, text = L[Options.PROFILE.border.textPrefix .. border] }
    end
    return list
end

function Options.DescribePixels(value)
    return tostring(ns.Round(value))
end

function Options.DescribePercent(value)
    return L["PERCENT"]:format(ns.Round(value * 100))
end

function Options.DescribeSeconds(value)
    return L["SECONDS"]:format(value)
end

--- Returns the value itself if the option can have it, the closest one if it is a number out of its limits, and the
--- default otherwise.
local function CorrectValue(option, value)
    if type(option.default) == "number" then
        value = tonumber(value) or option.default
        if option.isWhole then
            value = math.floor(value)
        end
        return ns.Clamp(value, option.min or value, option.max or value)
    end
    local isValid = type(value) == type(option.default) and (not option.choices or tContains(option.choices, value))
    if isValid then
        return value
    end
    return option.default
end

--- Fills in what `saved` lacks and corrects what cannot be, whatever was in it. Returns the same table.
--- @param options table Options.PROFILE, Options.CHARACTER or Options.GLOBAL
function Options.Correct(options, saved)
    for name, option in pairs(options) do
        saved[name] = CorrectValue(option, saved[name])
    end
    return saved
end
