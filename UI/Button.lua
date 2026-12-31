--[[----------------------------------------------------------------------------
    AssistantButtonVisualizer - Button
    The visualizer: a movable icon that shows the spell the assisted combat
    system suggests, so the suggestion can sit anywhere on the screen.

    The suggestion and its range change without any event telling addons
    about them, so they are polled while the visibility rules allow the
    button. Those rules are evaluated on events.
------------------------------------------------------------------------------]]

local _, ns = ...

local Button = ns:NewModule("Button")
local Client = ns.Client
local Assist = ns.Assist
local Visibility = ns.Visibility

local LEAST_SAMPLE = 0.2

local situation = {} -- of the character: see Core/Visibility.lua
local shown = false -- the visibility the button is heading to
local fadeGoal = 0 -- the alpha the button is heading to
local lastSuggestion = nil -- spell id or texture of the last suggestion
local sweptSpell = nil -- the spell whose cooldown is drawn
local isSweepOld = true -- whether the cooldown has to be asked again, although the spell is the same

--------------------------------------------------------------------------------
-- Frame
--------------------------------------------------------------------------------

local frame = CreateFrame("Frame", "AssistantButtonVisualizerFrame", UIParent)
frame:SetClampedToScreen(true)
frame:SetMovable(true)
frame:RegisterForDrag("LeftButton")
frame:Hide()
Button.frame = frame

local look = ns.Look.Create(frame)
frame.icon = look.icon

-- The mouse only reaches the frame while it is being moved: see Button:SetMoving.
local isDragged = false

frame:SetScript("OnDragStart", function(self)
    isDragged = true
    self:StartMoving()
end)

--- Leaves the button where it is, and saves the place.
local function Drop()
    if not isDragged then
        return
    end
    isDragged = false
    frame:StopMovingOrSizing()
    local point, _, relativePoint, x, y = frame:GetPoint()
    local settings = ns.settings
    settings.point, settings.relativePoint = point, relativePoint
    settings.x, settings.y = ns.Round(x, 1), ns.Round(y, 1)
end

frame:SetScript("OnDragStop", Drop)

--------------------------------------------------------------------------------
-- Suggestion
--------------------------------------------------------------------------------

--- Returns true when the value can be tested (it is not a secret value).
local function IsPlain(value)
    return not Client.IsSecret(value)
end

--- Tells apart the reasons why the spell cannot be used, like the default action buttons.
local function GetState(spellID)
    if not ns.settings.colorByState or (IsPlain(spellID) and spellID == nil) then
        return "NORMAL"
    end
    local usable, noPower = Client.IsSpellUsable(spellID)
    if Client.IsSpellInRange(spellID) == false then
        return "OUT_OF_RANGE"
    elseif noPower then
        return "NO_POWER"
    end
    return usable and "NORMAL" or "UNUSABLE"
end

--- Flashes when the suggestion changed. Secret values cannot be
--- compared, so they never flash.
local function CheckChange(spellID, texture)
    local key = spellID
    if not IsPlain(key) or key == nil then
        key = nil
        if IsPlain(texture) then
            key = texture
        end
    end
    if key ~= nil and key ~= lastSuggestion then
        if lastSuggestion ~= nil and ns.settings.glow then
            look:Flash()
        end
        lastSuggestion = key
    end
end

--- Draws the cooldown of the suggested spell, or none without one. It is only asked again when it can be another one: a
--- secret spell cannot be compared, so its cooldown is asked each time.
local function UpdateSweep(spellID)
    local isPlain = IsPlain(spellID)
    if isPlain and not isSweepOld and spellID == sweptSpell then
        return
    end
    isSweepOld = not isPlain
    sweptSpell = isPlain and spellID or nil
    local hasSweep = ns.settings.sweep and not (isPlain and spellID == nil)
    look:SetSweep(hasSweep and Client.GetSpellCooldown(spellID) or nil)
end

--- Reads the suggestion and draws it. Returns true when there is one.
function Button:UpdateSuggestion()
    local texture, spellID = Assist:GetSuggestion()
    local hasSuggestion = Client.IsSecret(texture) or texture ~= nil
    if hasSuggestion then
        look:SetSpell(texture, GetState(spellID))
        CheckChange(spellID, texture)
    else
        look:SetEmpty()
    end
    UpdateSweep(spellID)
    return hasSuggestion
end

--------------------------------------------------------------------------------
-- Visibility
--------------------------------------------------------------------------------

--- Returns true when the visibility rules allow the button. Whether there is
--- a suggestion to show is checked separately, while polling.
function Button:IsAllowed()
    if self.moving then
        return true
    end
    situation.isMounted = Client.IsMounted()
    situation.hasHostileTarget = Client.HasHostileTarget()
    situation.isInInstance = Client.IsInInstance()
    return Visibility.GetObstacle(ns.settings, situation) == nil
end

local function TargetAlpha()
    return Button.moving and (Button.sample or 1) or Visibility.GetAlpha(ns.settings, situation)
end

--- Shows the button with that opacity while it is moved, but never so little that it cannot be found.
function Button:SetSample(alpha)
    self.sample = math.max(alpha, LEAST_SAMPLE)
    self:Update()
end

--- Fades the button to `alpha`, then hides it when `hide` is set.
local function FadeTo(alpha, hide)
    look:FadeTo(alpha, Button.moving and 0 or ns.settings.fade, function()
        if hide and not shown then
            frame:Hide()
        end
    end)
end

--- Shows or hides the button with the configured fade.
--- Called on every poll, so a fade only starts when the goal changes.
local function SetShown(visible)
    local alpha = visible and TargetAlpha() or 0
    if visible == shown and alpha == fadeGoal then
        return
    end
    shown = visible
    fadeGoal = alpha
    if visible then
        if not frame:IsShown() then
            frame:SetAlpha(0)
            frame:Show()
        end
        FadeTo(TargetAlpha())
    elseif frame:IsShown() then
        FadeTo(0, true)
    end
end

--- Evaluates every rule and shows the button accordingly.
function Button:Update()
    if not self:IsAllowed() then
        self.poller:Hide()
        SetShown(false)
        return
    end
    self.poller:Show()
    local hasSuggestion = self:UpdateSuggestion()
    SetShown(hasSuggestion or self.moving or not ns.settings.hideWithoutSuggestion)
end

-- Polls the suggestion while the rules allow the button, even when it is
-- hidden because there is nothing to suggest.
local poller = CreateFrame("Frame")
poller:Hide()
Button.poller = poller
local elapsedSinceUpdate = 0
poller:SetScript("OnUpdate", function(_, elapsed)
    elapsedSinceUpdate = elapsedSinceUpdate + elapsed
    if elapsedSinceUpdate >= Button.interval then
        elapsedSinceUpdate = 0
        local hasSuggestion = Button:UpdateSuggestion()
        SetShown(hasSuggestion or Button.moving or not ns.settings.hideWithoutSuggestion)
    end
end)
Button.interval = 0.1

--------------------------------------------------------------------------------
-- Appearance
--------------------------------------------------------------------------------

function Button:ApplyPosition()
    local settings = ns.settings
    frame:ClearAllPoints()
    frame:SetPoint(settings.point, UIParent, settings.relativePoint, settings.x, settings.y)
end

--- Applies every setting of the active profile to the frame.
function Button:ApplySettings()
    self.interval = Assist:GetInterval()
    look:Apply(ns.settings)
    isSweepOld = true
    self:Update()
end

--- Lets the button be dragged and keeps it visible (used by the mover). The rest of the time clicks go through it: it
--- is a guide to look at, and must never be in the way of what is behind.
function Button:SetMoving(moving)
    self.moving = moving and true or false
    self.sample = nil
    if not self.moving then
        Drop() -- Escape can end it in the middle of a drag, and without the mouse the frame would not hear its end
    end
    frame:EnableMouse(self.moving)
    self:ApplySettings()
end

--------------------------------------------------------------------------------
-- Lifecycle
--------------------------------------------------------------------------------

function Button:OnLogin()
    frame:EnableMouse(false)
    situation.inCombat = Client.IsInCombat()
    self:ApplyPosition()
    self:ApplySettings()

    local function Update()
        self:Update()
    end
    ns:RegisterEvent("PLAYER_REGEN_DISABLED", function()
        situation.inCombat = true
        Update()
    end)
    ns:RegisterEvent("PLAYER_REGEN_ENABLED", function()
        situation.inCombat = false
        Update()
    end)
    ns:RegisterEvent("PLAYER_ENTERING_WORLD", Update)
    ns:RegisterEvent("PLAYER_TARGET_CHANGED", Update)
    ns:RegisterEvent("PLAYER_MOUNT_DISPLAY_CHANGED", Update)
    ns:RegisterEvent("UNIT_FLAGS", function(_, unit)
        if unit == "target" then
            Update()
        end
    end)

    ns:RegisterEvent("SPELL_UPDATE_COOLDOWN", function()
        isSweepOld = true -- the next look at the suggestion draws it
    end)

    ns:RegisterMessage(ns.MESSAGES.SETTINGS_CHANGED, function()
        self:ApplySettings()
    end)
    ns:RegisterMessage(ns.MESSAGES.PROFILE_CHANGED, function()
        self:ApplyPosition()
        self:ApplySettings()
    end)
    ns:RegisterMessage(ns.MESSAGES.POSITION_CHANGED, function()
        self:ApplyPosition()
    end)
end
