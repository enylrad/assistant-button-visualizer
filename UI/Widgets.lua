--[[----------------------------------------------------------------------------
    AssistantButtonVisualizer - Widgets
    Small factory of option widgets built from the client's own templates.

    Every widget with a value exposes :Refresh(), which reads it again.
    Texts given as locale keys follow the addon language.
------------------------------------------------------------------------------]]

local _, ns = ...

local Widgets = {}
ns.Widgets = Widgets
local L = ns.L

local MENU_MAX_HEIGHT = 380 -- a longer menu scrolls

--------------------------------------------------------------------------------
-- Localized texts
--------------------------------------------------------------------------------

-- Font strings whose text follows the active locale: { fontString, key }.
local localizedTexts = {}

function Widgets.SetLocalizedText(fontString, key)
    localizedTexts[#localizedTexts + 1] = { fontString, key }
    fontString:SetText(L[key])
end

--- Applies the active locale to every localized text.
function Widgets.RefreshTexts()
    for _, entry in ipairs(localizedTexts) do
        entry[1]:SetText(L[entry[2]])
    end
end

--------------------------------------------------------------------------------
-- Basic widgets
--------------------------------------------------------------------------------

function Widgets.CreateText(parent, template, key)
    local text = parent:CreateFontString(nil, "ARTWORK", template or "GameFontHighlight")
    text:SetJustifyH("LEFT")
    if key then
        Widgets.SetLocalizedText(text, key)
    end
    return text
end

function Widgets.CreateHeader(parent, key)
    local header = Widgets.CreateText(parent, "GameFontNormalLarge", key)
    local line = parent:CreateTexture(nil, "ARTWORK")
    line:SetColorTexture(1, 1, 1, 0.15)
    line:SetHeight(1)
    line:SetPoint("LEFT", header, "RIGHT", 8, 0)
    line:SetPoint("RIGHT", parent, "RIGHT", -16, 0)
    return header
end

function Widgets.CreateButton(parent, width, key, onClick)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(width, 22)
    if key then
        Widgets.SetLocalizedText(button:GetFontString(), key)
    end
    button:SetScript("OnClick", onClick)
    return button
end

function Widgets.CreateCheckbox(parent, key, getValue, setValue)
    local checkbox = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    checkbox:SetSize(26, 26)
    local label = Widgets.CreateText(checkbox, "GameFontHighlight", key)
    label:SetPoint("LEFT", checkbox, "RIGHT", 2, 1)
    checkbox:SetHitRectInsets(0, -240, 0, 0)

    checkbox:SetScript("OnClick", function(self)
        setValue(self:GetChecked() and true or false)
    end)
    checkbox.Refresh = function(self)
        self:SetChecked(getValue() and true or false)
    end
    return checkbox
end

--------------------------------------------------------------------------------
-- Slider
--------------------------------------------------------------------------------

--- Creates a captioned slider with stepper arrows. `format` turns a value into its label.
function Widgets.CreateSlider(parent, key, minValue, maxValue, step, format, getValue, setValue)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(260, 40)
    local caption = Widgets.CreateText(holder, "GameFontNormal", key)
    caption:SetPoint("TOPLEFT")

    local slider = CreateFrame("Frame", nil, holder, "MinimalSliderWithSteppersTemplate")
    slider:SetPoint("BOTTOMLEFT", 0, 0)
    slider:SetPoint("BOTTOMRIGHT", -44, 0)
    slider:SetHeight(20)

    local mixin = MinimalSliderWithSteppersMixin
    local steps = math.max(1, math.floor((maxValue - minValue) / step + 0.5))
    slider:Init(getValue(), minValue, maxValue, steps, { [mixin.Label.Right] = format })

    local updating = false
    slider:RegisterCallback(mixin.Event.OnValueChanged, function(_, value)
        if not updating then
            setValue(ns.Round(ns.Round(value / step) * step, 2))
        end
    end, holder)

    holder.Refresh = function()
        updating = true
        slider:SetValue(getValue())
        updating = false
    end
    return holder
end

--------------------------------------------------------------------------------
-- Dropdown
--------------------------------------------------------------------------------

--- Creates a dropdown. `buildOptions` returns a list of { value, label } and
--- is evaluated every time the menu is opened or refreshed.
function Widgets.CreateDropdown(parent, width, buildOptions, getValue, setValue)
    local dropdown = CreateFrame("DropdownButton", nil, parent, "WowStyle1DropdownTemplate")
    dropdown:SetWidth(width)
    dropdown:SetupMenu(function(_, root)
        root:SetScrollMode(MENU_MAX_HEIGHT)
        for _, option in ipairs(buildOptions()) do
            root:CreateRadio(option.label, function(value)
                return getValue() == value
            end, function(value)
                setValue(value)
            end, option.value)
        end
    end)
    dropdown.Refresh = function(self)
        if self.placeholderKey then
            self:SetDefaultText(L[self.placeholderKey])
        end
        self:GenerateMenu()
    end
    return dropdown
end

--- Text shown by a dropdown while nothing is selected (a locale key).
function Widgets.SetPlaceholder(dropdown, key)
    dropdown.placeholderKey = key
    dropdown:SetDefaultText(L[key])
end

--------------------------------------------------------------------------------
-- Settings registration
--------------------------------------------------------------------------------

--- Adds a panel to the game's AddOns settings. Returns its category.
function Widgets.RegisterPanel(panel, title)
    local category = Settings.RegisterCanvasLayoutCategory(panel, title)
    Settings.RegisterAddOnCategory(category)
    return category
end

--- Opens the game settings on the category of a panel.
function Widgets.OpenPanel(category)
    Settings.OpenToCategory(category:GetID())
end
