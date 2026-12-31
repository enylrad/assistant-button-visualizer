--[[----------------------------------------------------------------------------
    AssistantButtonVisualizer - The page of the options
    In Options > AddOns of the game, which draws it with its own controls and
    gives it its search and its button for the defaults. What each option can be
    is said in Core/Options.lua.

    A row has a name, and with it its texts: OPTION_<name>, TIP_<name> and, if it
    is a button, BUTTON_<name>.
------------------------------------------------------------------------------]]

local _, ns = ...

local Page = ns:NewModule("OptionsPage")
local Client = ns.Client
local Database = ns.Database
local Mover = ns.Mover
local Options = ns.Options
local L = ns.L

local PREFIX = "AssistantButtonVisualizer_" -- the game wants a name for each setting that no other addon has
local RELOAD = "ASSISTANTBUTTONVISUALIZER_RELOAD" -- and for each window
local CONFIRM = "ASSISTANTBUTTONVISUALIZER_CONFIRM"
local NO_PROFILE = "" -- what is chosen in a list of profiles that does something with one: it keeps nothing
local DECIMALS = 2 -- a slider gives 0.6000000238 for 0.6

local settings = {} -- the setting of the game of each row that has one, by its name

--------------------------------------------------------------------------------
-- Texts
--------------------------------------------------------------------------------

local function DescribePixels(value)
    return tostring(ns.Round(value))
end

local function DescribePercent(value)
    return L["PERCENT"]:format(ns.Round(value * 100))
end

local function DescribeSeconds(value)
    return L["SECONDS"]:format(value)
end

local function DescribeProfile(name)
    return name == Database.DEFAULT_PROFILE and L["PROFILE_SHARED"] or name
end

--------------------------------------------------------------------------------
-- Rows that have no effect
--------------------------------------------------------------------------------

local function GetOtherProfiles()
    local names = {}
    for _, name in ipairs(Database:GetProfileNames()) do
        if name ~= Database.activeProfile then
            names[#names + 1] = name
        end
    end
    return names
end

local function ExplainOnlyInCombat()
    return ns.settings.visibility == "COMBAT" and L["NO_EFFECT_ONLY_COMBAT"] or nil
end

-- When a row does nothing, it is dimmed and says why. `why` gives the reason, or nil if the row has its effect, and it
-- is asked again when the option called `after` changes.
local OBSTACLES = {
    border = {
        after = "shape",
        why = function()
            return ns.settings.shape == "soft" and L["NO_EFFECT_SOFT"] or nil
        end,
    },
    alphaOutOfCombat = { after = "visibility", why = ExplainOnlyInCombat },
    hideMounted = { after = "visibility", why = ExplainOnlyInCombat },
    center = {
        after = "mode",
        why = function()
            return Database:IsCentered() and L["NO_EFFECT_CENTERED"] or nil
        end,
    },
    copy = {
        after = "mode",
        why = function()
            return #GetOtherProfiles() == 0 and L["NO_EFFECT_NO_PROFILES"] or nil
        end,
    },
    delete = {
        after = "mode",
        why = function()
            return #Database:GetDeletableProfiles() == 0 and L["NO_EFFECT_NO_DELETABLE"] or nil
        end,
    },
}

--- What the row says with the mouse over it. It is a function because the reason of an obstacle comes and goes.
local function GetTip(name)
    local obstacle = OBSTACLES[name]
    return function()
        local reason = obstacle and obstacle.why()
        return reason and L["TIP_" .. name] .. "\n\n" .. reason or L["TIP_" .. name]
    end
end

local function WatchObstacle(initializer, name)
    local obstacle = OBSTACLES[name]
    if not obstacle then
        return
    end
    initializer:AddModifyPredicate(function()
        return not obstacle.why()
    end)
    -- It says CVar, and it takes the name of any setting. A parent would do the same, and would indent the row.
    initializer:AddEvaluateStateCVar(PREFIX .. obstacle.after)
end

--------------------------------------------------------------------------------
-- Settings of the game
--------------------------------------------------------------------------------

--- Makes the setting of the game that reads and changes one of the addon. Without a default, the button of the game for
--- the defaults leaves it alone.
local function Register(category, name, kind, default, get, set)
    local text = L["OPTION_" .. name]
    settings[name] = Settings.RegisterProxySetting(category, PREFIX .. name, kind, text, default, get, set)
    return settings[name]
end

--- Registers an option of the active profile.
local function RegisterOption(category, name)
    local default = Options.PROFILE[name].default
    return Register(category, name, type(default), default, function()
        return ns.settings[name]
    end, function(value)
        if type(value) == "number" then
            value = ns.Round(value, DECIMALS)
        end
        if ns.settings[name] == value then
            return
        end
        ns.settings[name] = value
        ns:SendMessage(ns.MESSAGES.SETTINGS_CHANGED)
        if name == "shape" then
            settings.border:NotifyUpdate() -- each shape has its own borders
        end
    end)
end

--- Lists the choices of an option of Core/Options.lua, for a dropdown.
local function ListChoices(option)
    return function()
        local list = Settings.CreateControlTextContainer()
        for _, choice in ipairs(option.choices) do
            list:Add(choice, L[option.textPrefix .. choice])
        end
        return list:GetData()
    end
end

--- Lists the borders of the shape. The one that is seen stands for the one that is saved, so that a border that this
--- shape cannot have comes back with a shape that can.
local function ListBorders()
    local list = Settings.CreateControlTextContainer()
    local seen = Options.GetBorder(ns.settings)
    for _, border in ipairs(Options.GetBorders(ns.settings.shape)) do
        list:Add(border == seen and ns.settings.border or border, L[Options.PROFILE.border.textPrefix .. border])
    end
    return list:GetData()
end

--- Lists the profiles that `getNames` gives, for a dropdown that does something with the one that is picked.
local function ListProfiles(getNames)
    return function()
        local list = Settings.CreateControlTextContainer()
        list:Add(NO_PROFILE, L["PICK_PROFILE"])
        for _, name in ipairs(getNames()) do
            list:Add(name, DescribeProfile(name))
        end
        return list:GetData()
    end
end

--------------------------------------------------------------------------------
-- What the rows do
--------------------------------------------------------------------------------

--- Asks in a small window of the game, and calls `run` if the answer is `yes`. `about` fills in the question.
local function Ask(window, question, about, yes, no, run)
    StaticPopup_AddDefinition(window, { -- each time, because its texts are in the language that there is now
        text = question,
        button1 = yes,
        button2 = no,
        OnAccept = function()
            run()
        end,
        timeout = 0, -- it does not go away by itself
        whileDead = true,
        hideOnEscape = true,
    })
    StaticPopup_Show(window, about)
end

--- Asks before losing what a profile has. The texts are the ones of the row.
local function Confirm(name, profile, run)
    Ask(CONFIRM, L["ASK_" .. name], DescribeProfile(profile), L["YES_" .. name], L["ASK_CANCEL"], run)
end

local function Move()
    if not Client.IsInCombat() then -- in combat the game does not let an addon close its windows
        HideUIPanel(SettingsPanel)
    end
    Mover:Start(false)
end

local function Center()
    Database:ResetPosition()
    ns:Print(L["POSITION_RESET"])
end

local function Copy(name)
    Confirm("copy", name, function()
        Database:CopyFrom(name)
        ns:Print(L["PROFILE_COPIED"], DescribeProfile(name))
    end)
end

local function Reset()
    Confirm("reset", Database.activeProfile, function()
        Database:ResetProfile()
        ns:Print(L["PROFILE_RESET_DONE"])
    end)
end

local function Delete(name)
    Confirm("delete", name, function()
        Database:DeleteProfile(name)
        ns:Print(L["PROFILE_DELETED"], DescribeProfile(name))
    end)
end

--- The game keeps the names of the rows as they were given. To change their language the interface has to load again: a
--- window of the game offers it, and goes away if the player goes back to the language that the page has.
local function OfferReload()
    if ns.activeLocale == Page.language then
        StaticPopup_Hide(RELOAD)
        return
    end
    Ask(RELOAD, L["RELOAD_TEXT"], nil, L["RELOAD_NOW"], L["RELOAD_LATER"], ReloadUI)
end

--------------------------------------------------------------------------------
-- The page
--------------------------------------------------------------------------------

function Page:Build()
    local category, layout = Settings.RegisterVerticalLayoutCategory(ns.title)
    self.category = category

    local function AddHeader(text)
        local header = CreateSettingsListSectionHeaderInitializer(text)
        layout:AddInitializer(header)
        return header
    end
    local function AddCheckbox(name)
        WatchObstacle(Settings.CreateCheckbox(category, RegisterOption(category, name), GetTip(name)), name)
    end
    local function AddSlider(name, describe)
        local option = Options.PROFILE[name]
        local slider = Settings.CreateSliderOptions(option.min, option.max, option.step)
        slider:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, describe)
        WatchObstacle(Settings.CreateSlider(category, RegisterOption(category, name), slider, GetTip(name)), name)
    end
    local function AddDropdown(name, setting, list)
        local dropdown = Settings.CreateDropdown(category, setting, list, GetTip(name))
        WatchObstacle(dropdown, name)
        return dropdown
    end
    local function AddChoice(name, list)
        AddDropdown(name, RegisterOption(category, name), list or ListChoices(Options.PROFILE[name]))
    end
    local function AddProfiles(name, getNames, run)
        local setting = Register(category, name, "string", nil, function()
            return NO_PROFILE
        end, run)
        -- Without its arrows: each one would pick the next profile.
        AddDropdown(name, setting, ListProfiles(getNames)).data.forceSteppersHidden = true
    end
    local function AddButton(name, run)
        local text, button = L["OPTION_" .. name], L["BUTTON_" .. name]
        local initializer = CreateSettingsButtonInitializer(text, button, run, GetTip(name), true)
        WatchObstacle(initializer, name)
        layout:AddInitializer(initializer)
    end

    AddHeader(L["HEADER_LOOK"])
    AddSlider("size", DescribePixels)
    AddChoice("shape")
    AddChoice("border", ListBorders)
    AddCheckbox("cropIcon")
    AddSlider("alphaCombat", DescribePercent)
    AddSlider("alphaOutOfCombat", DescribePercent)
    AddSlider("fade", DescribeSeconds)

    AddHeader(L["HEADER_SIGNALS"])
    AddCheckbox("glow")
    AddCheckbox("colorByState")

    AddHeader(L["HEADER_VISIBILITY"])
    AddChoice("visibility")
    AddCheckbox("hideMounted")
    AddCheckbox("hideWithoutSuggestion")

    AddHeader(L["HEADER_POSITION"])
    AddButton("move", Move)
    AddButton("center", Center)

    self.profileHeader = AddHeader(L["HEADER_PROFILE"])
    self.profileHeader.customNameUpdateFunc = function()
        return L["HEADER_PROFILE"]:format(DescribeProfile(Database.activeProfile))
    end
    local mode = Register(category, "mode", "string", nil, function()
        return Database:GetMode()
    end, function(value)
        Database:SetMode(value)
    end)
    AddDropdown("mode", mode, ListChoices(Options.CHARACTER.mode))
    AddProfiles("copy", GetOtherProfiles, Copy)
    AddButton("reset", Reset)
    AddProfiles("delete", function()
        return Database:GetDeletableProfiles()
    end, Delete)

    AddHeader(L["HEADER_LANGUAGE"])
    local language = Register(category, "locale", "string", nil, function()
        return ns.global.locale
    end, function(value)
        ns.global.locale = value
        ns:SetLocale(value)
    end)
    AddDropdown("locale", language, ListChoices(Options.GLOBAL.locale))

    Settings.RegisterAddOnCategory(category)
end

--- Shows what changed from outside of the page, or in all of it at once.
function Page:Refresh()
    for _, setting in pairs(settings) do
        setting:NotifyUpdate()
    end
    -- The game only reads the name of a header again with an event of its own.
    local header = SettingsPanel:GetSettingsList().ScrollBox:FindFrame(self.profileHeader)
    if header then
        header:OnEvent("SETTINGS_HEADER_TEXT_UPDATE")
    end
end

function Page:OnLogin()
    self.language = ns.activeLocale
    self:Build()

    local function Refresh()
        self:Refresh()
    end
    ns:RegisterMessage(ns.MESSAGES.PROFILE_CHANGED, function()
        StaticPopup_Hide(CONFIRM) -- it asked about the profile that was active, and would change this one
        Refresh()
    end)
    ns:RegisterMessage(ns.MESSAGES.PROFILE_DELETED, Refresh)
    ns:RegisterMessage(ns.MESSAGES.POSITION_CHANGED, Refresh)
    ns:RegisterMessage(ns.MESSAGES.MOVER_CHANGED, Refresh)
    ns:RegisterMessage(ns.MESSAGES.LOCALE_CHANGED, OfferReload)
end

--- Opens the options of the game on this page.
function Page:Open()
    Settings.OpenToCategory(self.category:GetID())
end
