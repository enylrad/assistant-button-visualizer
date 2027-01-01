--[[----------------------------------------------------------------------------
    AssistantButtonVisualizer - Preview
    The button as it is going to look, over a floor of the game and in a
    situation that the player wants to try. In combat it goes from one made-up
    suggestion to another, so that the flash is seen too.
------------------------------------------------------------------------------]]

local _, ns = ...

local Controls = ns.Controls
local Options = ns.Options
local Visibility = ns.Visibility
local L = ns.L

local FLOOR = "Interface\\AddOns\\" .. ns.name .. "\\Media\\Floor"
local SPELLS = { -- of several classes: any player knows what a spell looks like
    "Interface\\Icons\\Spell_Frost_FrostBolt02",
    "Interface\\Icons\\Spell_Fire_FlameBolt",
    "Interface\\Icons\\Ability_Warrior_SavageBlow",
    "Interface\\Icons\\Spell_Nature_Lightning",
}
local SPELL_SECONDS = 2
local SWEEP_SECONDS = 1.5 -- the global cooldown
local STAGE_SIZE = 300 -- the largest button and its flash fit
local CAPTION_HEIGHT = 30
local CAPTION_COLOR = { 0, 0, 0, 0.7 }
local HEADING_TOP, CHIPS_TOP = 10, 2

local Preview = {}
Preview.__index = Preview
ns.Preview = Preview

Preview.WIDTH = STAGE_SIZE
Preview.SPELL = SPELLS[1] -- for a picture of the button somewhere else

function Preview:CreateStage()
    local stage = CreateFrame("Frame", nil, self.frame)
    stage:SetSize(STAGE_SIZE, STAGE_SIZE)
    stage:SetPoint("TOP")
    stage:SetClipsChildren(true)
    local floor = stage:CreateTexture(nil, "BACKGROUND")
    floor:SetAllPoints()
    floor:SetTexture(FLOOR)
    ns.Skin.CreateInset(stage):SetAllPoints()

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
    local self = setmetatable({ onSpell = onSpell, spell = 0 }, Preview)
    self.frame = CreateFrame("Frame", nil, parent)
    self.stage = self:CreateStage()
    self.heading = Controls.CreateHeading(self.frame, STAGE_SIZE, "TRY_SITUATION")
    self.heading:SetPoint("TOPLEFT", self.stage, "BOTTOMLEFT", 0, -HEADING_TOP)
    local choices = {}
    for i, situation in ipairs(Visibility.SITUATIONS) do
        choices[i] = {
            text = "SITUATION_" .. situation.name,
            choose = function()
                self:Try(situation.name)
            end,
            isChosen = function()
                return self.situation == situation
            end,
        }
    end
    self.chips = Controls.CreateChips(self.frame, STAGE_SIZE, choices)
    self.chips:SetPoint("TOPLEFT", self.heading, "BOTTOMLEFT", 0, -CHIPS_TOP)
    self.notice = Controls.CreateNotice(self.frame, STAGE_SIZE)
    self.notice:SetPoint("BOTTOMLEFT")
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

--- Says whether the spell can be used: one of the states of Look.
function Preview:SetState(state)
    self.state = state
    self:Refresh()
end

function Preview:DrawSpell()
    self.look:SetSpell(SPELLS[self.spell], ns.settings.colorByState and self.state or nil)
end

--- Whether the cooldown is drawn: only in combat is something cast.
function Preview:HasSweep()
    return ns.settings.sweep and self.situation.inCombat
end

--- Shows how the cooldown is drawn, as if a spell had just been cast.
function Preview:Sweep()
    if self:HasSweep() then
        self.look:Sweep(SWEEP_SECONDS)
    end
end

function Preview:ShowNextSpell()
    self.elapsed = 0
    self.spell = self.spell % #SPELLS + 1
    self:DrawSpell()
    self.onSpell(SPELLS[self.spell])
end

function Preview:Tick(elapsed)
    self.elapsed = self.elapsed + elapsed
    if self.situation.inCombat and self.elapsed >= SPELL_SECONDS then
        self:ShowNextSpell()
        self:Sweep()
        if ns.settings.glow then
            self.look:Flash()
        end
    end
end

function Preview:Refresh()
    local settings = ns.settings
    self.look:Apply(settings)
    self.heading.Refresh()
    self.chips.Refresh()
    self.notice.Refresh()
    self:DrawSpell()
    if not self:HasSweep() then
        self.look:SetSweep(nil)
    end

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
