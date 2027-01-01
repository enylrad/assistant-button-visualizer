--[[----------------------------------------------------------------------------
    AssistantButtonVisualizer - Look
    Draws the icon of a spell over a frame, with the size, the shape, the border
    and the signals that some options say. The button is one, and there can be
    more, so that the options show how something looks before it is chosen.
------------------------------------------------------------------------------]]

local _, ns = ...

local EMPTY_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"
local BLIZZARD_BORDER = "Interface\\Buttons\\UI-Quickslot2"
local BLIZZARD_BORDER_SCALE = 64 / 36 -- the art is drawn for a 36 px button
local THIN_BORDER = 1
local CROP = 0.08

-- Masks that give the icon its shape, made by tools/art. The square shape uses
-- no mask.
local MEDIA = "Interface\\AddOns\\" .. ns.name .. "\\Media\\"
local SHAPE_MASKS = {
    rounded = MEDIA .. "Rounded",
    circle = MEDIA .. "Circle",
    soft = MEDIA .. "SoftCircle",
}

-- The sweep, which has the shape of the icon.
local SQUARE_SWEEP = "Interface\\Buttons\\WHITE8X8"
local SWEEP_COLOR = { 0, 0, 0, 0.8 }
local PICTURE_SECONDS, PICTURE_PART = 100, 0.65 -- how much is already uncovered in a picture of it

-- The flash. A round one covers the icon instead of ringing it, so it is dimmer.
local SQUARE_GLOW = { texture = "Interface\\Buttons\\UI-ActionButton-Border", color = { 1, 0.85, 0.3 }, scale = 1.9 }
local ROUND_GLOW = { texture = MEDIA .. "SoftCircle", color = { 0.6, 0.5, 0.2 }, scale = 1.5 }
local FLASH_IN, FLASH_OUT = 0.12, 0.35 -- seconds

-- Tints used by the default action buttons.
local COLORS = {
    NORMAL = { 1, 1, 1 },
    OUT_OF_RANGE = { 0.8, 0.1, 0.1 },
    NO_POWER = { 0.5, 0.5, 1 },
    UNUSABLE = { 0.4, 0.4, 0.4 },
}

local Look = {}
Look.__index = Look
ns.Look = Look

local function AddFade(pulse, from, to, duration, order)
    local fade = pulse:CreateAnimation("Alpha")
    fade:SetFromAlpha(from)
    fade:SetToAlpha(to)
    fade:SetDuration(duration)
    fade:SetOrder(order)
end

--- Creates what is drawn over `frame`. Nothing is seen until Apply.
function Look.Create(frame)
    local self = setmetatable({ frame = frame }, Look)

    -- Thin border: a black shape behind the icon, a little larger.
    self.background = frame:CreateTexture(nil, "BACKGROUND")
    self.background:SetColorTexture(0, 0, 0, 1)
    self.background:SetPoint("TOPLEFT", -THIN_BORDER, THIN_BORDER)
    self.background:SetPoint("BOTTOMRIGHT", THIN_BORDER, -THIN_BORDER)

    self.icon = frame:CreateTexture(nil, "ARTWORK")
    self.icon:SetAllPoints()

    self.masks = {}
    for _, texture in ipairs({ self.icon, self.background }) do
        local mask = frame:CreateMaskTexture()
        mask:SetAllPoints(texture)
        self.masks[texture] = mask
    end

    self.cooldown = CreateFrame("Cooldown", nil, frame, "CooldownFrameTemplate")
    self.cooldown:SetAllPoints()
    self.cooldown:SetDrawEdge(false)
    self.cooldown:SetDrawBling(false)
    self.cooldown:SetHideCountdownNumbers(true)
    self.cooldown.noCooldownCount = true -- what the addons that write the seconds look at

    -- The sweep darkens the icon, but not its frame nor the flash, which comes just when a sweep starts.
    local front = CreateFrame("Frame", nil, frame)
    front:SetAllPoints()
    front:SetFrameLevel(self.cooldown:GetFrameLevel() + 1)

    -- Blizzard border: the frame of the default action buttons.
    self.border = front:CreateTexture(nil, "OVERLAY")
    self.border:SetTexture(BLIZZARD_BORDER)
    self.border:SetPoint("CENTER")

    self.glow = front:CreateTexture(nil, "OVERLAY", nil, 1)
    self.glow:SetBlendMode("ADD")
    self.glow:SetPoint("CENTER")
    self.glow:SetAlpha(0)
    self.pulse = self.glow:CreateAnimationGroup()
    AddFade(self.pulse, 0, 1, FLASH_IN, 1)
    AddFade(self.pulse, 1, 0, FLASH_OUT, 2)
    return self
end

--- Puts the mask with the given file on the icon and on its border, or takes it off (nil).
function Look:SetMask(file)
    if file == self.maskFile then
        return
    end
    for texture, mask in pairs(self.masks) do
        if self.maskFile then
            texture:RemoveMaskTexture(mask)
        end
        if file then
            mask:SetTexture(file, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
            texture:AddMaskTexture(mask)
        end
    end
    self.maskFile = file
end

--- Draws it as the options say, with their size unless another one is given.
function Look:Apply(settings, size)
    size = size or settings.size
    self.frame:SetSize(size, size)

    local crop = settings.cropIcon and CROP or 0
    self.icon:SetTexCoord(crop, 1 - crop, crop, 1 - crop)
    self:SetMask(SHAPE_MASKS[settings.shape])
    self.cooldown:SetSwipeTexture(SHAPE_MASKS[settings.shape] or SQUARE_SWEEP, unpack(SWEEP_COLOR))

    local border = ns.Options.GetBorder(settings)
    self.background:SetShown(border == "thin")
    self.border:SetShown(border == "blizzard")
    self.border:SetSize(size * BLIZZARD_BORDER_SCALE, size * BLIZZARD_BORDER_SCALE)

    local glow = settings.shape == "square" and SQUARE_GLOW or ROUND_GLOW
    self.glow:SetTexture(glow.texture)
    self.glow:SetVertexColor(unpack(glow.color))
    self.glow:SetSize(size * glow.scale, size * glow.scale)
end

--- Shows the icon of a spell, tinted by whether it can be used.
--- @param state string|nil the name of one of the COLORS
function Look:SetSpell(texture, state)
    self.icon:SetTexture(texture)
    self.icon:SetDesaturated(false)
    self.icon:SetVertexColor(unpack(COLORS[state or "NORMAL"]))
end

--- Shows that there is no spell.
function Look:SetEmpty()
    self:SetSpell(EMPTY_ICON)
    self.icon:SetDesaturated(true)
end

--- Covers the icon and uncovers it until the spell is ready.
--- @param duration table|nil what Client.GetSpellCooldown gives; nil leaves the icon uncovered
function Look:SetSweep(duration)
    if duration then
        self.cooldown:SetCooldownFromDurationObject(duration)
    else
        self.cooldown:Clear()
    end
end

--- Covers the icon and uncovers it in that time, to show how it is.
function Look:Sweep(seconds)
    self.cooldown:SetCooldown(ns.Client.GetTime(), seconds)
end

--- Leaves the sweep in the middle of its way, for a picture of it.
function Look:HoldSweep()
    self.cooldown:SetCooldown(ns.Client.GetTime() - PICTURE_SECONDS * PICTURE_PART, PICTURE_SECONDS)
    self.cooldown:Pause()
end

--- Fades all of it to `alpha`, and calls `onEnd`, if there is one, when it is done.
function Look:FadeTo(alpha, seconds, onEnd)
    UIFrameFadeRemoveFrame(self.frame)
    if seconds <= 0 then
        self.frame:SetAlpha(alpha)
        if onEnd then
            onEnd()
        end
        return
    end
    local from = self.frame:GetAlpha()
    UIFrameFade(self.frame, {
        mode = alpha >= from and "IN" or "OUT",
        timeToFade = seconds,
        startAlpha = from,
        endAlpha = alpha,
        finishedFunc = onEnd,
    })
end

--- Leaves the glow lit, for a picture of it.
function Look:LightUp()
    self.glow:SetAlpha(1)
end

--- A short glow, which says that the spell changed.
function Look:Flash()
    self.pulse:Stop()
    self.pulse:Play()
end
