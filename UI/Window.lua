--[[----------------------------------------------------------------------------
    AssistantButtonVisualizer - Window
    Where the player changes the button: it is large at one side, showing each
    change at once, and what can be chosen is drawn at the other, in tabs. The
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
local FORM_HEIGHT = HEIGHT - TITLE_HEIGHT - FOOTER_HEIGHT - MARGIN
local CLOSE_BUTTON_SIZE, CLOSE_BUTTON_RISE = 28, 3 -- as in the windows of the game
local BACKGROUND = "Interface\\FrameGeneral\\UI-Background-Rock" -- a tile, the one of the windows of the game
local BACKGROUND_LEFT, BACKGROUND_RIGHT, BACKGROUND_BOTTOM = 6, 2, 2 -- what the frame of the game leaves
local HEADING_HEIGHT, GROUP_MARGIN, REASON_HEIGHT, LINE_MARGIN = 20, 10, 14, 6
local BUTTON_MARGIN = 6
local TAB_TOP, TAB_MARGIN, TAB_ICON_SIZE = 40, 2, 32
local TILE_ICON_SIZE = 40
local STYLE_ICON_SIZES = { DISCREET = 28, CLASSIC = 40, LARGE = 50 } -- they say which one is larger

local MEDIA = "Interface\\AddOns\\" .. ns.name .. "\\Media\\"
local VISIBILITY_PICTURES = { ALWAYS = "Eye", COMBAT = "Swords", HOSTILE = "Reticle", INSTANCE = "Portal" }
local VISIBILITY_SITUATIONS = { ALWAYS = "CALM", COMBAT = "COMBAT", HOSTILE = "HOSTILE", INSTANCE = "INSTANCE" }
local MODE_PICTURES = { account = "People", character = "Person", spec = "Specialist" }
local STATES = { "NORMAL", "OUT_OF_RANGE", "NO_POWER", "UNUSABLE" } -- the ones of Look

--- Returns the options of the active profile, with some of them changed.
local function With(changes)
    return setmetatable(changes, { __index = ns.settings })
end

--------------------------------------------------------------------------------
-- The forms, one in each tab
--------------------------------------------------------------------------------

--- Puts something under what the form has, and refreshes it from now on while its tab is open.
function Window:Add(control, height)
    control:SetPoint("TOPLEFT", self.form, "TOPLEFT", 0, -self.formHeight)
    self.formHeight = self.formHeight + (height or control:GetHeight())
    self.controls[#self.controls + 1] = control
    if control.SetSpell then
        self.pictures[#self.pictures + 1] = control
    end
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
--- @param getPicture function(value) gives the picture of that value, as Controls takes it
--- @param isDead function(value)|nil whether it cannot be chosen now
function Window:AddTiles(option, getChosen, choose, getPicture, isDead)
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
            picture = getPicture(value),
        }
    end
    self:Add(Controls.CreateTiles(self.form, FORM_WIDTH, choices))
end

--- Adds an option that is yes or no.
--- @param onChange function|nil what to show in the large button when the player changes it
function Window:AddCheck(name, picture, onChange)
    self:Add(Controls.CreateCheck(self.form, FORM_WIDTH, name, picture, function()
        if onChange then
            onChange()
        end
        ns.OptionsPage:Refresh()
    end))
    self.formHeight = self.formHeight + LINE_MARGIN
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

local function DrawAsItIs(look)
    look:Apply(ns.settings, TILE_ICON_SIZE)
end

--- Returns a picture of the button with some options changed, which can depend on the other ones.
local function DrawWith(getChanges)
    return {
        draw = function(look)
            look:Apply(With(getChanges()), TILE_ICON_SIZE)
        end,
    }
end

--- The borders that a shape cannot have are drawn over the square, which has them all.
local function DrawBorder(border)
    return DrawWith(function()
        return { border = border, shape = not CanHaveBorder(border) and "square" or nil }
    end)
end

function Window:CreateLook()
    self:AddHeading("OPTION_style")
    self:AddTiles({ choices = Styles.ORDER, textPrefix = "STYLE_" }, function()
        return Styles.Find(ns.settings)
    end, function(style)
        self.preview:Try("COMBAT") -- a style only has the opacity of the combat
        Styles.Apply(style)
    end, function(style)
        return {
            draw = function(look)
                look:Apply(Styles.LOOKS[style], STYLE_ICON_SIZES[style])
            end,
        }
    end)

    self:AddHeading("OPTION_shape")
    self:AddTiles(Options.PROFILE.shape, function()
        return ns.settings.shape
    end, function(shape)
        Database:Set("shape", shape)
    end, function(shape)
        return DrawWith(function()
            return { shape = shape }
        end)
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

--- Adds the states of the spell. The one that is chosen is seen in the large button.
function Window:AddStates()
    local choices = {}
    for i, state in ipairs(STATES) do
        choices[i] = {
            text = "STATE_" .. state,
            choose = function()
                self.preview:SetState(state)
                self:Refresh()
            end,
            isChosen = function()
                return self.preview.state == state
            end,
            isDead = function()
                return not ns.settings.colorByState
            end,
        }
    end
    self:Add(Controls.CreateChips(self.form, FORM_WIDTH, choices))
end

function Window:CreateSignals()
    self:AddHeading("HEADER_SIGNALS")
    self:AddCheck("glow", {
        draw = function(look)
            DrawAsItIs(look)
            look:LightUp()
        end,
    }, function()
        if ns.settings.glow then
            self.preview.look:Flash()
        end
    end)
    local cropped = DrawWith(function()
        return { cropIcon = true }
    end)
    self:AddCheck("cropIcon", cropped)
    self:AddCheck("colorByState", {
        draw = DrawAsItIs,
        setSpell = function(look, texture)
            look:SetSpell(texture, "OUT_OF_RANGE")
        end,
    })
    self:AddStates()
end

function Window:CreateVisibility()
    self:AddHeading("OPTION_visibility")
    self:AddTiles(Options.PROFILE.visibility, function()
        return ns.settings.visibility
    end, function(visibility)
        self.preview:Try(VISIBILITY_SITUATIONS[visibility])
        Database:Set("visibility", visibility)
    end, function(visibility)
        return { file = MEDIA .. VISIBILITY_PICTURES[visibility] }
    end)

    self:AddHeading("HEADER_ALSO")
    self:AddCheck("hideMounted", { file = MEDIA .. "Horseshoe" }, function()
        self.preview:Try("MOUNTED")
    end)
    self:AddCheck("hideWithoutSuggestion", {
        draw = DrawAsItIs,
        setSpell = function(look)
            look:SetEmpty()
        end,
    })

    self:AddHeading("HEADER_FADE")
    self:AddSlider("fade", Options.DescribeSeconds)
end

function Window:CreateProfiles()
    self:AddHeading("OPTION_mode")
    self:AddTiles(Options.CHARACTER.mode, function()
        return Database:GetMode()
    end, function(mode)
        Database:SetMode(mode)
    end, function(mode)
        return { file = MEDIA .. MODE_PICTURES[mode] }
    end)

    self:AddHeading("HEADER_SAVED")
    self:Add(ns.ProfileList.Create(self.form, FORM_WIDTH, FORM_HEIGHT - self.formHeight))
end

--------------------------------------------------------------------------------
-- The tabs
--------------------------------------------------------------------------------

-- In order, each one with the key of its name, its picture and the method that fills its form.
local TABS = {
    { name = "HEADER_LOOK", picture = "Look", create = "CreateLook" },
    { name = "HEADER_SIGNALS", picture = "Signals", create = "CreateSignals" },
    { name = "HEADER_VISIBILITY", picture = "Eye", create = "CreateVisibility" },
    { name = "TAB_PROFILES", picture = "Person", create = "CreateProfiles" },
}

--- Creates a tab of the game under the one before, and its form.
function Window:CreateTab(description, above)
    local button = CreateFrame("Frame", nil, self.frame, "LargeSideTabButtonTemplate")
    if above then
        button:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -TAB_MARGIN)
    else
        button:SetPoint("TOPLEFT", self.frame, "TOPRIGHT", 0, -TAB_TOP)
    end
    button.Icon:SetTexture(MEDIA .. description.picture)
    button:SetFillToInterior(true, TAB_ICON_SIZE)

    self.controls, self.formHeight = {}, 0
    self.form = CreateFrame("Frame", nil, self.frame)
    self.form:SetSize(FORM_WIDTH, FORM_HEIGHT)
    self.form:SetPoint("TOPRIGHT", -MARGIN, -(TITLE_HEIGHT + MARGIN))
    self[description.create](self)

    local tab = { name = description.name, button = button, form = self.form, controls = self.controls }
    button:SetCustomOnMouseUpHandler(function(_, mouseButton, isInside)
        if mouseButton == "LeftButton" and isInside then
            self:Choose(tab)
        end
    end)
    return tab
end

function Window:Choose(tab)
    self.tab = tab
    for _, other in ipairs(self.tabs) do
        other.form:SetShown(other == tab)
        other.button:SetChecked(other == tab)
    end
    self.preview:SetState("NORMAL") -- the others do not say why the icon has another color
    self:Refresh()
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

--- Creates the buttons under everything: what goes back at the left, and what goes somewhere else at the right.
function Window:CreateFooter()
    local frame = self.frame
    local undo = Controls.CreateButton(frame, "UNDO", function()
        Database:Undo()
    end, function()
        return not Database:CanUndo()
    end)
    undo:SetPoint("BOTTOMLEFT", MARGIN, MARGIN / 2)
    local defaults = Controls.CreateButton(frame, "DEFAULTS", ns.Dialogs.RestoreDefaults)
    defaults:SetPoint("LEFT", undo, "RIGHT", BUTTON_MARGIN, 0)

    local place = Controls.CreateButton(frame, "PLACE_ON_SCREEN", function()
        frame:Hide()
        ns.Mover:Start(false)
    end)
    place:SetPoint("BOTTOMRIGHT", -MARGIN, MARGIN / 2)
    local allOptions = Controls.CreateButton(frame, "ALL_OPTIONS", function()
        ns.OptionsPage:Open()
    end)
    allOptions:SetPoint("RIGHT", place, "LEFT", -BUTTON_MARGIN, 0)
    self.buttons = { undo, defaults, place, allOptions }
end

function Window:Build()
    local frame = CreateWindow()
    self.frame, self.pictures, self.tabs = frame, {}, {}
    for i, description in ipairs(TABS) do
        self.tabs[i] = self:CreateTab(description, i > 1 and self.tabs[i - 1].button)
    end
    frame:SetClampRectInsets(0, self.tabs[1].button:GetWidth(), 0, 0) -- the tabs do not leave the screen either

    self.preview = ns.Preview.Create(frame, function(texture)
        for _, picture in ipairs(self.pictures) do
            picture.SetSpell(texture)
        end
    end)
    self.preview.frame:SetSize(ns.Preview.WIDTH, FORM_HEIGHT)
    self.preview.frame:SetPoint("TOPLEFT", MARGIN, -(TITLE_HEIGHT + MARGIN))

    self:CreateFooter()
    self:Choose(self.tabs[1])
end

function Window:Refresh()
    if not self.frame or not self.frame:IsShown() then
        return
    end
    self.preview:Refresh()
    for _, button in ipairs(self.buttons) do
        button.Refresh()
    end
    for _, tab in ipairs(self.tabs) do
        tab.button.tooltipText = L[tab.name]
    end
    for _, control in ipairs(self.tab.controls) do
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
    for _, message in ipairs({ "SETTINGS_CHANGED", "PROFILE_CHANGED", "PROFILE_DELETED", "LOCALE_CHANGED" }) do
        ns:RegisterMessage(ns.MESSAGES[message], Refresh)
    end
end
