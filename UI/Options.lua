--[[----------------------------------------------------------------------------
    AssistantButtonVisualizer - The page of the options
    Registered in the game's AddOns settings. Sections: profile, visibility,
    appearance, position and language. Built from the factory in UI\Widgets.lua.
------------------------------------------------------------------------------]]

local _, ns = ...

local Page = ns:NewModule("OptionsPage")
local Database = ns.Database
local Mover = ns.Mover
local Options = ns.Options
local Widgets = ns.Widgets
local L = ns.L

local CONTENT_WIDTH = 580
local COLUMN = 300 -- x offset of the second column
local LINE = 28 -- height of a checkbox row
local DROPDOWN_WIDTH = 220

--------------------------------------------------------------------------------
-- Helpers
--------------------------------------------------------------------------------

local function Notify()
    ns:SendMessage(ns.MESSAGES.SETTINGS_CHANGED)
end

--- Getter and setter of a profile setting.
local function ProfileValue(key)
    return function()
        return ns.settings[key]
    end, function(value)
        ns.settings[key] = value
        Notify()
    end
end

--- Lists the choices of an option of Core/Options.lua, for a dropdown.
local function ChoicesOf(option)
    return function()
        local entries = {}
        for _, choice in ipairs(option.choices) do
            entries[#entries + 1] = { value = choice, label = L[option.textPrefix .. choice] }
        end
        return entries
    end
end

local function OtherProfileOptions()
    local options = {}
    for _, name in ipairs(Database:GetProfileNames()) do
        if name ~= Database.activeProfile then
            options[#options + 1] = { value = name, label = name }
        end
    end
    return options
end

local function Pixels(value)
    return tostring(ns.Round(value))
end

local function Percent(value)
    return ("%d%%"):format(ns.Round(value * 100))
end

local function Seconds(value)
    return ("%.1f s"):format(value)
end

--------------------------------------------------------------------------------
-- Panel
--------------------------------------------------------------------------------

function Page:BuildPanel(panel)
    local widgets = {}
    self.widgets = widgets

    local scrollFrame = CreateFrame("ScrollFrame", nil, panel, "ScrollFrameTemplate")
    scrollFrame:SetPoint("TOPLEFT", 0, -4)
    scrollFrame:SetPoint("BOTTOMRIGHT", -26, 4)
    local content = CreateFrame("Frame", nil, scrollFrame)
    content:SetSize(CONTENT_WIDTH + 32, 900)
    scrollFrame:SetScrollChild(content)

    local x = 16
    local y = -12

    local title = Widgets.CreateText(content, "GameFontNormalHuge")
    title:SetPoint("TOPLEFT", x, y)
    title:SetText(ns.coloredTitle)
    local version = Widgets.CreateText(content, "GameFontDisable")
    version:SetPoint("BOTTOMLEFT", title, "BOTTOMRIGHT", 8, 2)
    version:SetText("v" .. ns.Client.GetAddOnMetadata("Version"))

    local subtitle = Widgets.CreateText(content, "GameFontHighlightSmall", "OPTIONS_SUBTITLE")
    subtitle:SetPoint("TOPLEFT", x, y - 30)
    subtitle:SetWidth(CONTENT_WIDTH)
    subtitle:SetWordWrap(true)
    y = y - 70

    local function Header(key)
        local header = Widgets.CreateHeader(content, key)
        header:SetPoint("TOPLEFT", x, y)
        y = y - 28
    end

    local function Caption(key, offset)
        local caption = Widgets.CreateText(content, "GameFontNormal", key)
        caption:SetPoint("TOPLEFT", x + (offset or 0), y)
        return caption
    end

    local function Checkbox(name, key, offset)
        local getValue, setValue = ProfileValue(name)
        local checkbox = Widgets.CreateCheckbox(content, key, getValue, setValue)
        checkbox:SetPoint("TOPLEFT", x - 4 + (offset or 0), y)
        widgets[name] = checkbox
    end

    local function Slider(name, key, describe, offset)
        local option = Options.PROFILE[name]
        local getValue, setValue = ProfileValue(name)
        local slider =
            Widgets.CreateSlider(content, key, option.min, option.max, option.step, describe, getValue, setValue)
        slider:SetPoint("TOPLEFT", x + (offset or 0), y)
        widgets[name] = slider
    end

    local function Dropdown(name, offset)
        local choices = ChoicesOf(Options.PROFILE[name])
        local dropdown = Widgets.CreateDropdown(content, DROPDOWN_WIDTH, choices, ProfileValue(name))
        dropdown:SetPoint("TOPLEFT", x + (offset or 0), y)
        widgets[name] = dropdown
    end

    ------------------------------------------------------------------ Profile
    Header("SECTION_PROFILE")
    Caption("OPT_PROFILE_MODE")
    Caption("OPT_PROFILE_COPY", COLUMN)
    y = y - 18
    local modes = ChoicesOf(Options.CHARACTER.mode)
    widgets.mode = Widgets.CreateDropdown(content, DROPDOWN_WIDTH, modes, function()
        return Database:GetMode()
    end, function(value)
        Database:SetMode(value)
    end)
    widgets.mode:SetPoint("TOPLEFT", x, y)
    widgets.copy = Widgets.CreateDropdown(content, DROPDOWN_WIDTH, OtherProfileOptions, function()
        return nil
    end, function(value)
        Database:CopyFrom(value)
        ns:Print(L["PROFILE_COPIED"], value)
    end)
    widgets.copy:SetPoint("TOPLEFT", x + COLUMN, y)
    Widgets.SetPlaceholder(widgets.copy, "OPT_PROFILE_COPY_PICK")
    y = y - 32
    widgets.activeProfile = Widgets.CreateText(content, "GameFontHighlightSmall")
    widgets.activeProfile:SetPoint("TOPLEFT", x, y - 4)
    widgets.resetProfile = Widgets.CreateButton(content, 180, "OPT_PROFILE_RESET", function()
        Database:ResetProfile()
        ns:Print(L["PROFILE_RESET_DONE"])
    end)
    widgets.resetProfile:SetPoint("TOPLEFT", x + COLUMN, y)
    y = y - 40

    ------------------------------------------------------------------ Visibility
    Header("SECTION_VISIBILITY")
    Caption("OPT_VISIBILITY")
    y = y - 18
    Dropdown("visibility")
    Checkbox("hideMounted", "OPT_HIDE_MOUNTED", COLUMN)
    y = y - LINE
    Checkbox("hideWithoutSuggestion", "OPT_HIDE_EMPTY", COLUMN)
    y = y - LINE - 12

    ------------------------------------------------------------------ Appearance
    Header("SECTION_APPEARANCE")
    Slider("size", "OPT_SIZE", Pixels)
    Slider("fade", "OPT_FADE", Seconds, COLUMN)
    y = y - 52
    Slider("alphaCombat", "OPT_ALPHA_COMBAT", Percent)
    Slider("alphaOutOfCombat", "OPT_ALPHA_OOC", Percent, COLUMN)
    y = y - 56
    Caption("OPT_SHAPE")
    Caption("OPT_BORDER", COLUMN)
    y = y - 18
    Dropdown("shape")
    Dropdown("border", COLUMN)
    y = y - 30
    local shapeHelp = Widgets.CreateText(content, "GameFontDisableSmall", "OPT_SHAPE_HELP")
    shapeHelp:SetPoint("TOPLEFT", x, y)
    shapeHelp:SetWidth(CONTENT_WIDTH)
    shapeHelp:SetWordWrap(true)
    y = y - 22
    Checkbox("cropIcon", "OPT_CROP")
    Checkbox("glow", "OPT_GLOW", COLUMN)
    y = y - LINE
    Checkbox("colorByState", "OPT_COLOR_BY_STATE")
    y = y - LINE - 12

    ------------------------------------------------------------------ Position
    Header("SECTION_POSITION")
    Checkbox("locked", "OPT_LOCK")
    y = y - LINE - 4
    widgets.move = Widgets.CreateButton(content, 180, nil, function()
        Mover:Toggle()
    end)
    widgets.move:SetPoint("TOPLEFT", x, y)
    widgets.center = Widgets.CreateButton(content, 180, "OPT_RESET_POSITION", function()
        Database:ResetPosition()
        ns:Print(L["POSITION_RESET"])
    end)
    widgets.center:SetPoint("LEFT", widgets.move, "RIGHT", 10, 0)
    y = y - 28
    local editModeHelp = Widgets.CreateText(content, "GameFontDisableSmall", "OPT_EDIT_MODE_HELP")
    editModeHelp:SetPoint("TOPLEFT", x, y)
    editModeHelp:SetWidth(CONTENT_WIDTH)
    editModeHelp:SetWordWrap(true)
    y = y - 36

    ------------------------------------------------------------------ Language
    Header("SECTION_LANGUAGE")
    Caption("OPT_LANGUAGE")
    y = y - 18
    local languages = ChoicesOf(Options.GLOBAL.locale)
    widgets.language = Widgets.CreateDropdown(content, DROPDOWN_WIDTH, languages, function()
        return ns.global.locale
    end, function(value)
        ns.global.locale = value
        ns:SetLocale(value)
    end)
    widgets.language:SetPoint("TOPLEFT", x, y)
    y = y - 40

    content:SetHeight(-y + 16)
end

function Page:Refresh()
    local widgets = self.widgets
    if not widgets then
        return
    end
    Widgets.RefreshTexts()
    for _, name in ipairs({
        "mode",
        "copy",
        "visibility",
        "hideMounted",
        "hideWithoutSuggestion",
        "size",
        "fade",
        "alphaCombat",
        "alphaOutOfCombat",
        "shape",
        "border",
        "cropIcon",
        "glow",
        "colorByState",
        "locked",
        "language",
    }) do
        widgets[name]:Refresh()
    end
    widgets.activeProfile:SetText(L["PROFILE_ACTIVE"]:format(Database.activeProfile or "?"))
    widgets.move:SetText(Mover.active and L["OPT_MOVE_DONE"] or L["OPT_MOVE"])
end

function Page:OnInitialize()
    local panel = CreateFrame("Frame")
    panel:Hide()
    panel:SetScript("OnShow", function()
        if not self.widgets then
            self:BuildPanel(panel)
        end
        self:Refresh()
    end)
    self.category = Widgets.RegisterPanel(panel, ns.title)

    local function RefreshIfShown()
        if panel:IsShown() then
            self:Refresh()
        end
    end
    for _, message in ipairs({
        ns.MESSAGES.SETTINGS_CHANGED,
        ns.MESSAGES.LOCALE_CHANGED,
        ns.MESSAGES.PROFILE_CHANGED,
        ns.MESSAGES.MOVER_CHANGED,
    }) do
        ns:RegisterMessage(message, RefreshIfShown)
    end
end

--- Opens the game settings on this addon's page.
function Page:Open()
    Widgets.OpenPanel(self.category)
end
