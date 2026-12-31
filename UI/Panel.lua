--[[----------------------------------------------------------------------------
    AssistantButtonVisualizer - Panel
    Where the player changes the button: it is large at one side, showing each
    change at once, and what can be chosen is drawn at the other, in tabs. It is
    seen in two places, each one with its own: the window of the addon and its
    page in the options of the game.
------------------------------------------------------------------------------]]

local _, ns = ...

local Controls = ns.Controls
local Database = ns.Database
local Options = ns.Options
local L = ns.L

local FORM_WIDTH, FORM_HEIGHT = 416, 442
local MARGIN = 16
local FOOTER_HEIGHT = 32
local INSET_PADDING, INSET_FOOTER_MARGIN = 8, 4 -- of the sunken panel around the form
local REASON_HEIGHT = 14
local BUTTON_MARGIN = 6
local TAB_TOP, TAB_MARGIN = 2, 2

local ICONS = "Interface\\Icons\\"
local VISIBILITY_ICONS = {
    ALWAYS = "Ability_EyeOfTheOwl",
    COMBAT = "Ability_DualWield",
    HOSTILE = "Ability_Hunter_SniperShot",
    INSTANCE = "Spell_Arcane_PortalDalaran",
}
local VISIBILITY_SITUATIONS = { ALWAYS = "CALM", COMBAT = "COMBAT", HOSTILE = "HOSTILE", INSTANCE = "INSTANCE" }
local MODE_ICONS = { account = "Spell_Holy_PrayerOfSpirit", character = "INV_Helmet_06", spec = "INV_Misc_Book_11" }
local STATES = { "NORMAL", "OUT_OF_RANGE", "NO_POWER", "UNUSABLE" } -- the ones of Look

local Panel = {}
Panel.__index = Panel
ns.Panel = Panel

Panel.WIDTH = ns.Preview.WIDTH + MARGIN + FORM_WIDTH
Panel.HEIGHT = FORM_HEIGHT + FOOTER_HEIGHT
Panel.MARGIN = MARGIN -- what it needs around it. The tabs are at its right, after it

--------------------------------------------------------------------------------
-- What each tab has
--------------------------------------------------------------------------------

--- Returns what puts the large button in a situation, where what changed is seen.
function Panel:Trying(situation)
    return function()
        self.preview:Try(situation)
    end
end

function Panel:CreateLook(form)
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
function Panel:AddStates(form)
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

function Panel:CreateSignals(form)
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

function Panel:CreateVisibility(form)
    form:AddHeading("OPTION_visibility")
    form:AddTiles(Options.PROFILE.visibility, function()
        return ns.settings.visibility
    end, function(visibility)
        self.preview:Try(VISIBILITY_SITUATIONS[visibility])
        Database:Set("visibility", visibility)
    end, function(visibility)
        return { icon = ICONS .. VISIBILITY_ICONS[visibility] }
    end)

    form:AddHeading("HEADER_ALSO")
    form:AddCheck("hideMounted", { icon = ICONS .. "Ability_Mount_RidingHorse" }, self:Trying("MOUNTED"))
    form:AddCheck("hideWithoutSuggestion", {
        draw = form:Draw().draw,
        setSpell = function(look)
            look:SetEmpty()
        end,
    })

    form:AddHeading("HEADER_FADE")
    form:AddSlider("fade", Options.DescribeSeconds)
end

function Panel:CreateProfiles(form)
    form:AddHeading("OPTION_mode")
    form:AddTiles(Options.CHARACTER.mode, function()
        return Database:GetMode()
    end, function(mode)
        Database:SetMode(mode)
    end, function(mode)
        return { icon = ICONS .. MODE_ICONS[mode] }
    end)

    form:AddHeading("HEADER_SAVED")
    form:Add(ns.ProfileList.Create(form.frame, FORM_WIDTH, FORM_HEIGHT - form.height))
end

--------------------------------------------------------------------------------
-- The tabs
--------------------------------------------------------------------------------

-- In order, each one with the key of its name, its icon and the method that fills its form.
local TABS = {
    { name = "HEADER_LOOK", icon = "INV_Inscription_TradeSkill01", create = "CreateLook" },
    { name = "HEADER_SIGNALS", icon = "Spell_Nature_Lightning", create = "CreateSignals" },
    { name = "HEADER_VISIBILITY", icon = VISIBILITY_ICONS.ALWAYS, create = "CreateVisibility" },
    { name = "TAB_PROFILES", icon = MODE_ICONS.character, create = "CreateProfiles" },
}

--- Creates a tab of the game under the one before, and its form.
function Panel:CreateTab(description, above)
    local button = CreateFrame("Frame", nil, self.frame, "LargeSideTabButtonTemplate")
    if above then
        button:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -TAB_MARGIN)
    else
        button:SetPoint("TOPLEFT", self.frame, "TOPRIGHT", MARGIN, -TAB_TOP)
    end
    button.Icon:SetTexture(ICONS .. description.icon)
    button:SetFillToInterior(true)

    local form = ns.Form.Create(self.frame, FORM_WIDTH)
    form.frame:SetPoint("TOPRIGHT")
    self[description.create](self, form)

    local tab = { name = description.name, button = button, form = form }
    button:SetCustomOnMouseUpHandler(function(_, mouseButton, isInside)
        if mouseButton == "LeftButton" and isInside then
            self:Choose(tab)
        end
    end)
    return tab
end

function Panel:Choose(tab)
    self.tab = tab
    for _, other in ipairs(self.tabs) do
        other.form.frame:SetShown(other == tab)
        other.button:SetChecked(other == tab)
    end
    self.preview:SetState("NORMAL") -- the others do not say why the icon has another color
    self:Refresh()
end

--------------------------------------------------------------------------------
-- The panel
--------------------------------------------------------------------------------

--- Creates the buttons under everything: what goes back at the left, and what goes somewhere else at the right.
function Panel:CreateFooter(leave)
    local frame = self.frame
    local undo = Controls.CreateButton(frame, "UNDO", function()
        Database:Undo()
    end, function()
        return not Database:CanUndo()
    end)
    undo:SetPoint("BOTTOMLEFT")
    local defaults = Controls.CreateButton(frame, "DEFAULTS", ns.Dialogs.RestoreDefaults)
    defaults:SetPoint("LEFT", undo, "RIGHT", BUTTON_MARGIN, 0)

    local place = Controls.CreateButton(frame, "PLACE_ON_SCREEN", function()
        leave()
        ns.Mover:Start(false)
    end)
    place:SetPoint("BOTTOMRIGHT")
    local allOptions = Controls.CreateButton(frame, "ALL_OPTIONS", function()
        ns.OptionsPage:OpenList()
    end)
    allOptions:SetPoint("RIGHT", place, "LEFT", -BUTTON_MARGIN, 0)
    local language = Controls.CreateDropdown(frame, Options.GLOBAL.locale, "LANGUAGE", function()
        return ns.global.locale
    end, function(locale)
        ns.global.locale = locale
        ns:SetLocale(locale)
        ns.Window:Refresh() -- the language can be the same one, chosen in another way
    end)
    language:SetPoint("RIGHT", allOptions, "LEFT", -BUTTON_MARGIN, 0)
    self.buttons = { undo, defaults, place, allOptions, language }
end

--- Creates it, with its tab of the look open.
--- @param leave function takes away what it is in, to place the button on the screen
function Panel.Create(parent, leave)
    local self = setmetatable({ tabs = {} }, Panel)
    self.frame = CreateFrame("Frame", nil, parent)
    self.frame:SetSize(Panel.WIDTH, Panel.HEIGHT)
    local inset = ns.Skin.CreateInset(self.frame)
    inset:SetPoint("TOPLEFT", self.frame, "TOPRIGHT", -FORM_WIDTH - INSET_PADDING, INSET_PADDING)
    inset:SetPoint("BOTTOMRIGHT", INSET_PADDING, FOOTER_HEIGHT - INSET_FOOTER_MARGIN)
    for i, description in ipairs(TABS) do
        self.tabs[i] = self:CreateTab(description, i > 1 and self.tabs[i - 1].button)
    end
    self.preview = ns.Preview.Create(self.frame, function(texture)
        for _, tab in ipairs(self.tabs) do
            tab.form:SetSpell(texture)
        end
    end)
    self.preview.frame:SetSize(ns.Preview.WIDTH, FORM_HEIGHT)
    self.preview.frame:SetPoint("TOPLEFT")
    self:CreateFooter(leave)
    self:Choose(self.tabs[1])
    return self
end

--- Returns how wide the tabs are, which the game decides.
function Panel:GetTabsWidth()
    return self.tabs[1].button:GetWidth()
end

--- Shows what the active profile has now, if somebody is looking.
function Panel:Refresh()
    if not self.frame:IsVisible() then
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
