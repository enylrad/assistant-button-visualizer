--[[----------------------------------------------------------------------------
    AssistantButtonVisualizer - Styles
    Ready-made looks for the button. A style changes how it looks, and never
    where it is, when it is seen or how much of it is seen out of combat: with
    no opacity there, players hide it.

    The style in use is not saved. It is worked out from the options, so a
    button that the player changed by hand has none.
------------------------------------------------------------------------------]]

local _, ns = ...

local L = ns.L
local Options = ns.Options

local Styles = {}
ns.Styles = Styles

-- As the options list them.
Styles.ORDER = { "DISCREET", "CLASSIC", "LARGE" }

Styles.ORIGINAL = "CLASSIC" -- the button as it comes
Styles.CUSTOM = "CUSTOM" -- what the options show for a button that has no style. It cannot be chosen

Styles.LOOKS = {
    DISCREET = { size = 40, shape = "soft", border = "none", cropIcon = true, glow = false, alphaCombat = 0.8 },
    CLASSIC = { size = 64, shape = "square", border = "thin", cropIcon = true, glow = true, alphaCombat = 1 },
    LARGE = { size = 96, shape = "rounded", border = "thin", cropIcon = true, glow = true, alphaCombat = 1 },
}

--- Returns whether the button looks like a style. The border is the one that is seen, which can be another than the one
--- that is saved.
local function HasLook(settings, look)
    for name, value in pairs(look) do
        local seen = name == "border" and Options.GetBorder(settings) or settings[name]
        if seen ~= value then
            return false
        end
    end
    return true
end

--- Returns the name of the style that these options make, or nil if they make none.
function Styles.Find(settings)
    for _, name in ipairs(Styles.ORDER) do
        if HasLook(settings, Styles.LOOKS[name]) then
            return name
        end
    end
end

--- Lists the styles, in the order they are shown, as { value, text }. The one of a button without style is only there
--- while the button is so.
function Styles.List(settings)
    local list = {}
    for i, name in ipairs(Styles.ORDER) do
        list[i] = { value = name, text = L["STYLE_" .. name] }
    end
    if not Styles.Find(settings) then
        list[#list + 1] = { value = Styles.CUSTOM, text = L["STYLE_" .. Styles.CUSTOM] }
    end
    return list
end

--- Gives the active profile the look of a style.
function Styles.Apply(name)
    for option, value in pairs(Styles.LOOKS[name]) do
        ns.settings[option] = value
    end
    ns:SendMessage(ns.MESSAGES.SETTINGS_CHANGED)
end
