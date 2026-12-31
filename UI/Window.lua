--[[----------------------------------------------------------------------------
    AssistantButtonVisualizer - Window
    Where the player gives the button its look: the button large at one side,
    showing each change at once, and what can be chosen at the other, drawn. The
    page of the options of the game has every option, and a search.
------------------------------------------------------------------------------]]

local _, ns = ...

local Window = ns:NewModule("Window")
local Controls = ns.Controls
local Database = ns.Database
local Options = ns.Options
local Styles = ns.Styles
local L = ns.L

local FRAME_NAME = "AssistantButtonVisualizerWindow" -- the game asks for a global name to close it with Escape
local FORM_WIDTH = 416
local MARGIN, TITLE_HEIGHT, FOOTER_HEIGHT = 16, 22, 40
local WIDTH = ns.Preview.WIDTH + FORM_WIDTH + 3 * MARGIN
local HEIGHT = 520
local CLOSE_BUTTON_SIZE, CLOSE_BUTTON_RISE = 28, 3 -- as in the windows of the game
local BACKGROUND = "Interface\\FrameGeneral\\UI-Background-Rock" -- a tile, the one of the windows of the game
local BACKGROUND_LEFT, BACKGROUND_RIGHT, BACKGROUND_BOTTOM = 6, 2, 2 -- what the frame of the game leaves
local HEADING_HEIGHT, GROUP_MARGIN, REASON_HEIGHT = 20, 10, 14
local TILE_ICON_SIZE = 40
local STYLE_ICON_SIZES = { DISCREET = 28, CLASSIC = 40, LARGE = 50 } -- they say which one is larger

--- Returns the options of the active profile, with some of them changed.
local function With(changes)
    return setmetatable(changes, { __index = ns.settings })
end

--------------------------------------------------------------------------------
-- The form
--------------------------------------------------------------------------------

--- Puts something under what the form has, and refreshes it from now on.
function Window:Add(control, height)
    control:SetPoint("TOPLEFT", self.form, "TOPLEFT", 0, -self.formHeight)
    self.formHeight = self.formHeight + (height or control:GetHeight())
    self.controls[#self.controls + 1] = control
end

--- Adds a line of text. `getText` is asked for it each time.
function Window:AddText(font, height, getText)
    local text = Controls.CreateText(self.form, font)
    function text.Refresh()
        text:SetText(getText())
    end
    self:Add(text, height)
end

function Window:AddHeading(textKey)
    self.formHeight = self.formHeight + (self.formHeight > 0 and GROUP_MARGIN or 0)
    self:AddText("GameFontNormal", HEADING_HEIGHT, function()
        return L[textKey]
    end)
end

--- Adds a drawn choice for each value of an option.
--- @param draw function(look, value) draws the button with that value
--- @param isDead function(value)|nil whether it cannot be chosen now
function Window:AddTiles(option, getChosen, choose, draw, isDead)
    local choices = {}
    for i, value in ipairs(option.choices) do
        choices[i] = {
            text = option.textPrefix .. value,
            choose = function()
                choose(value)
                ns.OptionsPage:Refresh()
            end,
            isChosen = function()
                return getChosen() == value
            end,
            isDead = isDead and function()
                return isDead(value)
            end,
            draw = function(look)
                draw(look, value)
            end,
        }
    end
    local tiles = Controls.CreateTiles(self.form, FORM_WIDTH, choices)
    self:Add(tiles)
    self.tiles[#self.tiles + 1] = tiles
end

--- Adds a number. Changing it puts the button in the situation where it is seen.
function Window:AddSlider(name, describe, situation)
    self:Add(Controls.CreateSlider(self.form, FORM_WIDTH, name, describe, function()
        if situation then
            self.preview:Try(situation)
        end
        ns.OptionsPage:Refresh()
    end))
end

--- Returns whether the shape of now can have that border.
local function CanHaveBorder(border)
    return Options.GetBorder(With({ border = border })) == border
end

local function IsBorderDead(border)
    return not Options.HasEffect("border", ns.settings) or not CanHaveBorder(border)
end

--- The borders that a shape cannot have are drawn over the square, which has them all.
local function DrawBorder(look, border)
    look:Apply(With({ border = border, shape = not CanHaveBorder(border) and "square" or nil }), TILE_ICON_SIZE)
end

function Window:CreateLook()
    self:AddHeading("OPTION_style")
    self:AddTiles({ choices = Styles.ORDER, textPrefix = "STYLE_" }, function()
        return Styles.Find(ns.settings)
    end, function(style)
        self.preview:Try("COMBAT") -- a style only has the opacity of the combat
        Styles.Apply(style)
    end, function(look, style)
        look:Apply(Styles.LOOKS[style], STYLE_ICON_SIZES[style])
    end)

    self:AddHeading("OPTION_shape")
    self:AddTiles(Options.PROFILE.shape, function()
        return ns.settings.shape
    end, function(shape)
        Database:Set("shape", shape)
    end, function(look, shape)
        look:Apply(With({ shape = shape }), TILE_ICON_SIZE)
    end)

    self:AddHeading("OPTION_border")
    self:AddTiles(Options.PROFILE.border, function()
        return Options.GetBorder(ns.settings)
    end, function(border)
        Database:Set("border", border)
    end, DrawBorder, IsBorderDead)
    self:AddText("GameFontDisableSmall", REASON_HEIGHT, function()
        if not Options.HasEffect("border", ns.settings) then
            return L["NO_EFFECT_SOFT"]
        end
        return ns.settings.shape ~= "square" and L["TIP_border"] or ""
    end)

    self:AddHeading("HEADER_SIZE")
    self:AddSlider("size", Options.DescribePixels)
    self:AddSlider("alphaCombat", Options.DescribePercent, "COMBAT")
    self:AddSlider("alphaOutOfCombat", Options.DescribePercent, "CALM")
end

--------------------------------------------------------------------------------
-- The window
--------------------------------------------------------------------------------

--- Dresses the frame as the windows of the game, which can be dragged from anywhere that does nothing else.
local function CreateWindow()
    local frame = CreateFrame("Frame", FRAME_NAME, UIParent, "DefaultPanelBaseTemplate")
    frame:Hide()
    frame:SetSize(WIDTH, HEIGHT)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("HIGH")
    frame:SetToplevel(true) -- a click brings it over the options of the game
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function()
        frame:StartMoving()
    end)
    frame:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
    end)
    frame.TitleContainer.TitleText:SetText(ns.title)
    tinsert(UISpecialFrames, FRAME_NAME)

    local background = frame:CreateTexture(nil, "BACKGROUND")
    background:SetTexture(BACKGROUND, "REPEAT", "REPEAT")
    background:SetHorizTile(true)
    background:SetVertTile(true)
    background:SetPoint("TOPLEFT", BACKGROUND_LEFT, -TITLE_HEIGHT)
    background:SetPoint("BOTTOMRIGHT", -BACKGROUND_RIGHT, BACKGROUND_BOTTOM)

    local close = CreateFrame("Button", nil, frame, "UIPanelCloseButtonNoScripts")
    close:SetSize(CLOSE_BUTTON_SIZE, CLOSE_BUTTON_SIZE)
    close:SetPoint("TOPRIGHT", 0, CLOSE_BUTTON_RISE)
    close:SetScript("OnClick", function()
        frame:Hide()
    end)
    return frame
end

function Window:Build()
    self.controls, self.tiles, self.formHeight = {}, {}, 0
    local frame = CreateWindow()
    self.frame = frame

    self.form = CreateFrame("Frame", nil, frame)
    self.form:SetSize(FORM_WIDTH, HEIGHT - TITLE_HEIGHT - FOOTER_HEIGHT)
    self.form:SetPoint("TOPRIGHT", -MARGIN, -(TITLE_HEIGHT + MARGIN))
    self:CreateLook()

    self.preview = ns.Preview.Create(frame, function(texture)
        for _, tiles in ipairs(self.tiles) do
            tiles.SetSpell(texture)
        end
    end)
    self.preview.frame:SetSize(ns.Preview.WIDTH, HEIGHT - TITLE_HEIGHT - FOOTER_HEIGHT)
    self.preview.frame:SetPoint("TOPLEFT", MARGIN, -(TITLE_HEIGHT + MARGIN))

    self.place = Controls.CreateButton(frame, "PLACE_ON_SCREEN", function()
        frame:Hide()
        ns.Mover:Start(false)
    end)
    self.place:SetPoint("BOTTOMRIGHT", -MARGIN, MARGIN / 2)
    self.allOptions = Controls.CreateButton(frame, "ALL_OPTIONS", function()
        ns.OptionsPage:Open()
    end)
    self.allOptions:SetPoint("BOTTOMLEFT", MARGIN, MARGIN / 2)
    self.controls[#self.controls + 1] = self.place
    self.controls[#self.controls + 1] = self.allOptions
end

function Window:Refresh()
    if not self.frame or not self.frame:IsShown() then
        return
    end
    self.preview:Refresh()
    for _, control in ipairs(self.controls) do
        control.Refresh()
    end
end

function Window:Open()
    if not self.frame then
        self:Build()
    end
    self.frame:Show()
    self.frame:Raise()
    self:Refresh()
end

function Window:OnLogin()
    local function Refresh()
        self:Refresh()
    end
    for _, message in ipairs({ "SETTINGS_CHANGED", "PROFILE_CHANGED", "LOCALE_CHANGED" }) do
        ns:RegisterMessage(ns.MESSAGES[message], Refresh)
    end
end
