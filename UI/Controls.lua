--[[----------------------------------------------------------------------------
    AssistantButtonVisualizer - Controls
    The pieces that the windows of the addon are made of. Each one has a Refresh
    that shows what the active profile has now, in the language of now.
------------------------------------------------------------------------------]]

local _, ns = ...

local L = ns.L

local Controls = {}
ns.Controls = Controls

local BUTTON_HEIGHT, BUTTON_PADDING = 24, 24
local EDGE_WIDTH = 1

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
--- @param choice table { text, choose, isChosen }: the key of its text, what a click does, and whether it is chosen now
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
    end
    return button
end
