--[[----------------------------------------------------------------------------
    AssistantButtonVisualizer - Preview
    The button as it is going to look, over a landscape and in a situation that
    the player wants to try. In combat it goes from one made-up suggestion to
    another, so that the flash is seen too.
------------------------------------------------------------------------------]]

local _, ns = ...

local Controls = ns.Controls
local Options = ns.Options
local Visibility = ns.Visibility
local L = ns.L

local LANDSCAPE = "Interface\\AddOns\\" .. ns.name .. "\\Media\\Landscape"
local SPELLS = { -- of several classes: any player knows what a spell looks like
    "Interface\\Icons\\Spell_Frost_FrostBolt02",
    "Interface\\Icons\\Spell_Fire_FlameBolt",
    "Interface\\Icons\\Ability_Warrior_SavageBlow",
    "Interface\\Icons\\Spell_Nature_Lightning",
}
local SPELL_SECONDS = 2
local STAGE_SIZE = 300 -- the largest button and its flash fit
local CAPTION_HEIGHT = 30
local CAPTION_COLOR = { 0, 0, 0, 0.7 }
local CHIP_HEIGHT, CHIP_PADDING, CHIP_MARGIN = 24, 20, 5
local HEADING_TOP, CHIPS_TOP = 14, 6

local Preview = {}
Preview.__index = Preview
ns.Preview = Preview

Preview.WIDTH = STAGE_SIZE

function Preview:CreateStage()
    local stage = CreateFrame("Frame", nil, self.frame)
    stage:SetSize(STAGE_SIZE, STAGE_SIZE)
    stage:SetPoint("TOP")
    stage:SetClipsChildren(true)
    local landscape = stage:CreateTexture(nil, "BACKGROUND")
    landscape:SetAllPoints()
    landscape:SetTexture(LANDSCAPE)

    local button = CreateFrame("Frame", nil, stage)
    button:SetPoint("CENTER", 0, CAPTION_HEIGHT / 2)
    self.look = ns.Look.Create(button)

    local caption = CreateFrame("Frame", nil, stage)
    caption:SetPoint("BOTTOMLEFT")
    caption:SetPoint("BOTTOMRIGHT")
    caption:SetHeight(CAPTION_HEIGHT)
    local shade = caption:CreateTexture(nil, "BACKGROUND")
    shade:SetAllPoints()
    shade:SetColorTexture(unpack(CAPTION_COLOR))
    self.caption = Controls.CreateText(caption, "GameFontHighlight")
    self.caption:SetPoint("CENTER")
    return stage
end

--- Creates it. `onSpell` is told the icon of each new suggestion.
function Preview.Create(parent, onSpell)
    local self = setmetatable({ onSpell = onSpell, chips = {}, spell = 0 }, Preview)
    self.frame = CreateFrame("Frame", nil, parent)
    self.stage = self:CreateStage()
    self.heading = Controls.CreateText(self.frame, "GameFontNormal")
    self.heading:SetPoint("TOPLEFT", self.stage, "BOTTOMLEFT", 0, -HEADING_TOP)
    for i, situation in ipairs(Visibility.SITUATIONS) do
        self.chips[i] = Controls.CreateChoice(self.frame, {
            text = "SITUATION_" .. situation.name,
            choose = function()
                self:Try(situation.name)
            end,
            isChosen = function()
                return self.situation == situation
            end,
        })
    end
    self:SetSituation("COMBAT")
    self:ShowNextSpell()
    self.frame:SetScript("OnUpdate", function(_, elapsed)
        self:Tick(elapsed)
    end)
    return self
end

function Preview:SetSituation(name)
    for _, situation in ipairs(Visibility.SITUATIONS) do
        if situation.name == name then
            self.situation = situation
        end
    end
end

--- Puts the button in a situation: the name of one of Visibility.SITUATIONS.
function Preview:Try(name)
    self:SetSituation(name)
    self:Refresh()
end

function Preview:ShowNextSpell()
    self.elapsed = 0
    self.spell = self.spell % #SPELLS + 1
    self.look:SetSpell(SPELLS[self.spell])
    self.onSpell(SPELLS[self.spell])
end

function Preview:Tick(elapsed)
    self.elapsed = self.elapsed + elapsed
    if self.situation.inCombat and self.elapsed >= SPELL_SECONDS then
        self:ShowNextSpell()
        if ns.settings.glow then
            self.look:Flash()
        end
    end
end

--- Puts the situations in lines, as many in each one as there is room for.
function Preview:PlaceChips()
    local x, y = 0, 0
    for _, chip in ipairs(self.chips) do
        chip.Refresh()
        local width = chip.label:GetStringWidth() + CHIP_PADDING
        if x > 0 and x + width > STAGE_SIZE then
            x, y = 0, y + CHIP_HEIGHT + CHIP_MARGIN
        end
        chip:SetSize(width, CHIP_HEIGHT)
        chip:SetPoint("TOPLEFT", self.heading, "BOTTOMLEFT", x, -CHIPS_TOP - y)
        x = x + width + CHIP_MARGIN
    end
end

function Preview:Refresh()
    local settings = ns.settings
    self.look:Apply(settings)
    self.heading:SetText(L["TRY_SITUATION"])
    self:PlaceChips()

    local obstacle = Visibility.GetObstacle(settings, self.situation)
    local alpha = obstacle and 0 or Visibility.GetAlpha(settings, self.situation)
    if obstacle then
        self.caption:SetText(L["HIDDEN_" .. obstacle])
    else
        self.caption:SetText(L["SEEN_AT"]:format(Options.DescribePercent(alpha)))
    end
    if alpha ~= self.alpha then
        self.alpha = alpha
        self.look:FadeTo(alpha, settings.fade)
    end
end
