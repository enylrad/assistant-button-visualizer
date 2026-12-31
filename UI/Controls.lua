--[[----------------------------------------------------------------------------
    AssistantButtonVisualizer - Controls
    The pieces that the windows of the addon are made of. Each one has a Refresh
    that shows what the active profile has now, in the language of now.
------------------------------------------------------------------------------]]

local _, ns = ...

local Options = ns.Options
local Database = ns.Database
local L = ns.L

local Controls = {}
ns.Controls = Controls

local BUTTON_HEIGHT, BUTTON_PADDING = 24, 24
local EDGE_WIDTH = 1
local TILE_MARGIN = 5
local PICTURE_SIZE = 50
local TILE_HEIGHT = 76
local LINE_HEIGHT, LINE_TEXT_WIDTH, NUMBER_WIDTH = 28, 104, 44
local SLIDER_HEIGHT = 20
local DIMMED_ALPHA = 0.35

-- The edge, the fill and the font of what can be chosen, as it is and while it is the chosen one.
local PLAIN = { edge = { 0.44, 0.4, 0.35 }, fill = { 0.13, 0.11, 0.1 }, font = "GameFontHighlightSmall" }
local CHOSEN = { edge = { 1, 0.82, 0 }, fill = { 0.29, 0.23, 0.06 }, font = "GameFontNormalSmall" }
local LIT = { 1, 1, 1, 0.08 } -- over the one that the mouse is on

function Controls.CreateText(parent, font)
    return parent:CreateFontString(nil, "ARTWORK", font)
end

--- Creates a red button of the game, as wide as its text needs.
function Controls.CreateButton(parent, textKey, onClick)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetScript("OnClick", onClick)
    function button.Refresh()
        button:SetText(L[textKey])
        button:SetSize(button:GetTextWidth() + BUTTON_PADDING, BUTTON_HEIGHT)
    end
    return button
end

--- Creates a button that stays lit while it is the chosen one.
--- @param choice table { text, choose, isChosen, isDead }: the key of its text, what a click does, whether it is
---   chosen now, and whether it cannot be chosen now
function Controls.CreateChoice(parent, choice)
    local button = CreateFrame("Button", nil, parent)
    local edge = button:CreateTexture(nil, "BACKGROUND", nil, 1)
    edge:SetAllPoints()
    local fill = button:CreateTexture(nil, "BACKGROUND", nil, 2)
    fill:SetPoint("TOPLEFT", EDGE_WIDTH, -EDGE_WIDTH)
    fill:SetPoint("BOTTOMRIGHT", -EDGE_WIDTH, EDGE_WIDTH)
    local light = button:CreateTexture(nil, "HIGHLIGHT")
    light:SetAllPoints()
    light:SetColorTexture(unpack(LIT))
    button.label = Controls.CreateText(button, PLAIN.font)
    button.label:SetPoint("CENTER")
    button:SetScript("OnClick", choice.choose)
    function button.Refresh()
        local colors = choice.isChosen() and CHOSEN or PLAIN
        edge:SetColorTexture(unpack(colors.edge))
        fill:SetColorTexture(unpack(colors.fill))
        button.label:SetFontObject(colors.font)
        button.label:SetText(L[choice.text])
        local isDead = choice.isDead ~= nil and choice.isDead()
        button:SetEnabled(not isDead)
        button:SetAlpha(isDead and DIMMED_ALPHA or 1)
    end
    return button
end

--- Creates a line of choices with a picture each, as wide as `width` between all of them.
--- @param choices table a list of what CreateChoice takes, with `draw(look)`, which draws the button over the picture
function Controls.CreateTiles(parent, width, choices)
    local line = CreateFrame("Frame", nil, parent)
    line:SetSize(width, TILE_HEIGHT)
    local tileWidth = (width - (#choices - 1) * TILE_MARGIN) / #choices
    local tiles, looks = {}, {}
    for i, choice in ipairs(choices) do
        local tile = Controls.CreateChoice(line, choice)
        tile:SetSize(tileWidth, TILE_HEIGHT)
        tile:SetPoint("LEFT", (i - 1) * (tileWidth + TILE_MARGIN), 0)
        tile.label:ClearAllPoints()
        tile.label:SetPoint("BOTTOM", 0, TILE_MARGIN)
        local picture = CreateFrame("Frame", nil, tile)
        picture:SetPoint("CENTER", tile, "TOP", 0, -(TILE_MARGIN + PICTURE_SIZE / 2))
        tiles[i], looks[i] = tile, ns.Look.Create(picture)
    end
    function line.Refresh()
        for i, tile in ipairs(tiles) do
            tile.Refresh()
            choices[i].draw(looks[i])
        end
    end
    --- Puts the icon of a spell in every picture.
    function line.SetSpell(texture)
        for _, look in ipairs(looks) do
            look:SetSpell(texture)
        end
    end
    return line
end

--- Creates the line of an option of the profile that is a number.
--- @param onChange function what to do after the player changes it
function Controls.CreateSlider(parent, width, name, describe, onChange)
    local option = Options.PROFILE[name]
    local line = CreateFrame("Frame", nil, parent)
    line:SetSize(width, LINE_HEIGHT)
    local text = Controls.CreateText(line, "GameFontHighlight")
    text:SetPoint("LEFT")
    local slider = CreateFrame("Frame", nil, line, "MinimalSliderWithSteppersTemplate")
    slider:SetSize(width - LINE_TEXT_WIDTH - NUMBER_WIDTH, SLIDER_HEIGHT)
    slider:SetPoint("LEFT", LINE_TEXT_WIDTH, 0)
    slider:Init(ns.settings[name], option.min, option.max, (option.max - option.min) / option.step, {
        [MinimalSliderWithSteppersMixin.Label.Right] = describe,
    })
    local isRefreshing = false -- the slider says the same of a change of the player and of one of ours
    slider:RegisterCallback(MinimalSliderWithSteppersMixin.Event.OnValueChanged, function(_, value)
        if not isRefreshing then
            Database:Set(name, value)
            onChange()
        end
    end, slider)
    function line.Refresh()
        text:SetText(L["SLIDER_" .. name])
        isRefreshing = true
        slider:SetValue(ns.settings[name])
        slider:FormatValue(ns.settings[name]) -- in the language of now, also if the number is the same
        isRefreshing = false
        local hasEffect = Options.HasEffect(name, ns.settings)
        slider:SetEnabled(hasEffect)
        line:SetAlpha(hasEffect and 1 or DIMMED_ALPHA)
    end
    return line
end
