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
local L = ns.L

local FRAME_NAME = "AssistantButtonVisualizerWindow" -- the game asks for a global name to close it with Escape
local FORM_WIDTH = 416
local MARGIN, FOOTER_HEIGHT = 16, 40
local TITLE_HEIGHT = Controls.TITLE_HEIGHT
local WIDTH = ns.Preview.WIDTH + FORM_WIDTH + 3 * MARGIN
local HEIGHT = 520
local FORM_HEIGHT = HEIGHT - TITLE_HEIGHT - FOOTER_HEIGHT - MARGIN
local REASON_HEIGHT = 14
local BUTTON_MARGIN = 6
local TAB_TOP, TAB_MARGIN, TAB_ICON_SIZE = 40, 2, 32

local MEDIA = "Interface\\AddOns\\" .. ns.name .. "\\Media\\"
local VISIBILITY_PICTURES = { ALWAYS = "Eye", COMBAT = "Swords", HOSTILE = "Reticle", INSTANCE = "Portal" }
local VISIBILITY_SITUATIONS = { ALWAYS = "CALM", COMBAT = "COMBAT", HOSTILE = "HOSTILE", INSTANCE = "INSTANCE" }
local MODE_PICTURES = { account = "People", character = "Person", spec = "Specialist" }
local STATES = { "NORMAL", "OUT_OF_RANGE", "NO_POWER", "UNUSABLE" } -- the ones of Look

--------------------------------------------------------------------------------
-- What each tab has
--------------------------------------------------------------------------------

--- Returns what puts the large button in a situation, where what changed is seen.
function Window:Trying(situation)
    return function()
        self.preview:Try(situation)
    end
end

function Window:CreateLook(form)
    form:AddHeading("OPTION_style")
    form:AddStyles(self:Trying("COMBAT")) -- a style only has the opacity of the combat
    form:AddHeading("OPTION_shape")
    form:AddShapes()
    form:AddHeading("OPTION_border")
    form:AddBorders()
    form:AddText("GameFontDisableSmall", REASON_HEIGHT, function()
        if not Options.HasEffect("border", ns.settings) then
            return L["NO_EFFECT_SOFT"]
        end
        return ns.settings.shape ~= "square" and L["TIP_border"] or ""
    end)
    form:AddHeading("HEADER_SIZE")
    form:AddSlider("size", Options.DescribePixels)
    form:AddSlider("alphaCombat", Options.DescribePercent, self:Trying("COMBAT"))
    form:AddSlider("alphaOutOfCombat", Options.DescribePercent, self:Trying("CALM"))
end

--- Adds the states of the spell. The one that is chosen is seen in the large button.
function Window:AddStates(form)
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
    form:Add(Controls.CreateChips(form.frame, FORM_WIDTH, choices))
end

function Window:CreateSignals(form)
    local asItIs = form:Draw()
    form:AddHeading("HEADER_SIGNALS")
    form:AddCheck("glow", {
        draw = function(look)
            asItIs.draw(look)
            look:LightUp()
        end,
    }, function()
        if ns.settings.glow then
            self.preview.look:Flash()
        end
    end)
    form:AddCheck("sweep", {
        draw = function(look)
            asItIs.draw(look)
            look:HoldSweep()
        end,
    }, function()
        self.preview:Try("COMBAT")
        self.preview:Sweep()
    end)
    local cropped = form:Draw(function()
        return { cropIcon = true }
    end)
    form:AddCheck("cropIcon", cropped)
    form:AddCheck("colorByState", {
        draw = asItIs.draw,
        setSpell = function(look, texture)
            look:SetSpell(texture, "OUT_OF_RANGE")
        end,
    })
    self:AddStates(form)
end

function Window:CreateVisibility(form)
    form:AddHeading("OPTION_visibility")
    form:AddTiles(Options.PROFILE.visibility, function()
        return ns.settings.visibility
    end, function(visibility)
        self.preview:Try(VISIBILITY_SITUATIONS[visibility])
        Database:Set("visibility", visibility)
    end, function(visibility)
        return { file = MEDIA .. VISIBILITY_PICTURES[visibility] }
    end)

    form:AddHeading("HEADER_ALSO")
    form:AddCheck("hideMounted", { file = MEDIA .. "Horseshoe" }, self:Trying("MOUNTED"))
    form:AddCheck("hideWithoutSuggestion", {
        draw = form:Draw().draw,
        setSpell = function(look)
            look:SetEmpty()
        end,
    })

    form:AddHeading("HEADER_FADE")
    form:AddSlider("fade", Options.DescribeSeconds)
end

function Window:CreateProfiles(form)
    form:AddHeading("OPTION_mode")
    form:AddTiles(Options.CHARACTER.mode, function()
        return Database:GetMode()
    end, function(mode)
        Database:SetMode(mode)
    end, function(mode)
        return { file = MEDIA .. MODE_PICTURES[mode] }
    end)

    form:AddHeading("HEADER_SAVED")
    form:Add(ns.ProfileList.Create(form.frame, FORM_WIDTH, FORM_HEIGHT - form.height))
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

    local form = ns.Form.Create(self.frame, FORM_WIDTH)
    form.frame:SetPoint("TOPRIGHT", -MARGIN, -(TITLE_HEIGHT + MARGIN))
    self[description.create](self, form)

    local tab = { name = description.name, button = button, form = form }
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
        other.form.frame:SetShown(other == tab)
        other.button:SetChecked(other == tab)
    end
    self.preview:SetState("NORMAL") -- the others do not say why the icon has another color
    self:Refresh()
end

--------------------------------------------------------------------------------
-- The window
--------------------------------------------------------------------------------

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
    local frame = Controls.CreateWindow(WIDTH, HEIGHT, function()
        self.frame:Hide()
    end, FRAME_NAME)
    frame:SetPoint("CENTER")
    tinsert(UISpecialFrames, FRAME_NAME)
    self.frame, self.tabs = frame, {}
    for i, description in ipairs(TABS) do
        self.tabs[i] = self:CreateTab(description, i > 1 and self.tabs[i - 1].button)
    end
    frame:SetClampRectInsets(0, self.tabs[1].button:GetWidth(), 0, 0) -- the tabs do not leave the screen either

    self.preview = ns.Preview.Create(frame, function(texture)
        for _, tab in ipairs(self.tabs) do
            tab.form:SetSpell(texture)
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
    self.tab.form:Refresh()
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
    ns:RegisterEvent("PLAYER_SPECIALIZATION_CHANGED", Refresh) -- another one can have suggestions
end
