--[[----------------------------------------------------------------------------
    AssistantButtonVisualizer - The pages of the options
    In Options > AddOns of the game. The first one has the drawings of the
    window, see UI/Window.lua. Under it is the list of all the options, which the
    game draws with its own controls and gives its search and its button for the
    defaults. What each option can be is said in Core/Options.lua.

    A row of the list has a name, and with it its texts: OPTION_<name>,
    TIP_<name> and, if it is a button, BUTTON_<name>.
------------------------------------------------------------------------------]]

local _, ns = ...

local Page = ns:NewModule("OptionsPage")
local Client = ns.Client
local Database = ns.Database
local Dialogs = ns.Dialogs
local Mover = ns.Mover
local Options = ns.Options
local Styles = ns.Styles
local L = ns.L

local PREFIX = "AssistantButtonVisualizer_" -- the game wants a name for each setting that no other addon has
local RELOAD = "ASSISTANTBUTTONVISUALIZER_RELOAD" -- and for each question
local NO_PROFILE = "" -- what is chosen in a list of profiles that does something with one: it keeps nothing

local settings = {} -- the setting of the game of each row that has one, by its name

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

--- Returns what gives the reason of an option of the profile.
local function ExplainOption(name, reason)
    return function()
        return not Options.HasEffect(name, ns.settings) and L[reason] or nil
    end
end

-- When a row does nothing, it is dimmed and says why. `why` gives the reason, or nil if the row has its effect, and it
-- is asked again when the option called `after` changes.
local OBSTACLES = {
    border = { after = "shape", why = ExplainOption("border", "NO_EFFECT_SOFT") },
    alphaOutOfCombat = { after = "visibility", why = ExplainOption("alphaOutOfCombat", "NO_EFFECT_ONLY_COMBAT") },
    hideMounted = { after = "visibility", why = ExplainOption("hideMounted", "NO_EFFECT_ONLY_COMBAT") },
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
        Database:Set(name, value)
        settings.style:NotifyUpdate()
        if name == "shape" then
            settings.border:NotifyUpdate() -- each shape has its own borders
        end
    end)
end

--- Registers the style, which is none of the options and changes several.
local function RegisterStyle(category)
    return Register(category, "style", "string", Styles.ORIGINAL, function()
        return Styles.Find(ns.settings) or Styles.CUSTOM
    end, function(value)
        if value == Styles.CUSTOM then
            return
        end
        Styles.Apply(value)
        for option in pairs(Styles.LOOKS[value]) do
            settings[option]:NotifyUpdate()
        end
    end)
end

--- Gives a list of { value, text } as a dropdown of the game takes it.
local function ToDropdown(list)
    local container = Settings.CreateControlTextContainer()
    for _, choice in ipairs(list) do
        container:Add(choice.value, choice.text)
    end
    return container:GetData()
end

local function ListChoices(option)
    return function()
        return ToDropdown(Options.ListChoices(option))
    end
end

local function ListBorders()
    return ToDropdown(Options.ListBorders(ns.settings))
end

local function ListStyles()
    return ToDropdown(Styles.List(ns.settings))
end

--- Lists the profiles that `getNames` gives, for a dropdown that does something with the one that is picked.
local function ListProfiles(getNames)
    return function()
        local list = { { value = NO_PROFILE, text = L["PICK_PROFILE"] } }
        for _, name in ipairs(getNames()) do
            list[#list + 1] = { value = name, text = Dialogs.DescribeProfile(name) }
        end
        return ToDropdown(list)
    end
end

--------------------------------------------------------------------------------
-- What the rows do
--------------------------------------------------------------------------------

--- Closes the options of the game, unless the player fights: then the game does not let an addon do it.
local function Leave()
    if not Client.InCombatLockdown() then
        HideUIPanel(SettingsPanel)
    end
end

local function Move()
    Leave()
    Mover:Start(false)
end

local function Center()
    Database:ResetPosition()
    ns:Print(L["POSITION_RESET"])
end

--- The game keeps the names of the rows as they were given. To change their language the interface has to load again: a
--- window of the game offers it, and goes away if the player goes back to the language that the page has.
local function OfferReload()
    if ns.activeLocale == Page.language then
        StaticPopup_Hide(RELOAD)
        return
    end
    Dialogs.Ask(RELOAD, L["RELOAD_TEXT"], nil, L["RELOAD_NOW"], L["RELOAD_LATER"], ReloadUI)
end

--------------------------------------------------------------------------------
-- The page
--------------------------------------------------------------------------------

function Page:Build()
    self.main = Settings.RegisterCanvasLayoutCategory(ns.Window:CreatePage(Leave), ns.title)
    local category, layout = Settings.RegisterVerticalLayoutSubcategory(self.main, L["ALL_OPTIONS"])
    self.list = category

    local function AddHeader(text, tooltip)
        local header = CreateSettingsListSectionHeaderInitializer(text, tooltip)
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

    -- First of all, and only when there is something to say. A long reason is cut, and is whole under the mouse.
    local notice = AddHeader(L["NO_SUGGESTIONS"], function()
        return ns.Assist:GetObstacle() or ""
    end)
    notice.customNameUpdateFunc = function()
        return ns.Controls.DescribeObstacle() or ""
    end
    notice:AddShownPredicate(function()
        return ns.Assist:GetObstacle() ~= nil
    end)

    AddHeader(L["HEADER_LOOK"])
    AddDropdown("style", RegisterStyle(category), ListStyles)
    AddSlider("size", Options.DescribePixels)
    AddChoice("shape")
    AddChoice("border", ListBorders)
    AddCheckbox("cropIcon")
    AddSlider("alphaCombat", Options.DescribePercent)
    AddSlider("alphaOutOfCombat", Options.DescribePercent)
    AddSlider("fade", Options.DescribeSeconds)

    AddHeader(L["HEADER_SIGNALS"])
    AddCheckbox("glow")
    AddCheckbox("colorByState")
    AddCheckbox("sweep")

    AddHeader(L["HEADER_VISIBILITY"])
    AddChoice("visibility")
    AddCheckbox("hideMounted")
    AddCheckbox("hideWithoutSuggestion")

    AddHeader(L["HEADER_POSITION"])
    AddButton("move", Move)
    AddButton("center", Center)

    self.profileHeader = AddHeader(L["HEADER_PROFILE"])
    self.profileHeader.customNameUpdateFunc = function()
        return L["HEADER_PROFILE"]:format(Dialogs.DescribeProfile(Database.activeProfile))
    end
    local mode = Register(category, "mode", "string", nil, function()
        return Database:GetMode()
    end, function(value)
        Database:SetMode(value)
    end)
    AddDropdown("mode", mode, ListChoices(Options.CHARACTER.mode))
    AddProfiles("copy", GetOtherProfiles, Dialogs.CopyProfile)
    AddButton("reset", Dialogs.ResetProfile)
    AddProfiles("delete", function()
        return Database:GetDeletableProfiles()
    end, Dialogs.DeleteProfile)

    AddHeader(L["HEADER_LANGUAGE"])
    local language = Register(category, "locale", "string", nil, function()
        return ns.global.locale
    end, function(value)
        ns.global.locale = value
        ns:SetLocale(value)
    end)
    AddDropdown("locale", language, ListChoices(Options.GLOBAL.locale))

    Settings.RegisterAddOnCategory(self.main)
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
    ns:RegisterMessage(ns.MESSAGES.PROFILE_CHANGED, Refresh)
    ns:RegisterMessage(ns.MESSAGES.PROFILE_DELETED, Refresh)
    ns:RegisterMessage(ns.MESSAGES.POSITION_CHANGED, Refresh)
    ns:RegisterMessage(ns.MESSAGES.MOVER_CHANGED, Refresh)
    ns:RegisterMessage(ns.MESSAGES.LOCALE_CHANGED, OfferReload)
end

--- Opens the options of the game on a page. In combat the game does not let an addon do it.
local function OpenPage(category)
    if Client.InCombatLockdown() then
        ns:Print(L["OPTIONS_IN_COMBAT"])
        return
    end
    Settings.OpenToCategory(category:GetID())
end

--- Opens them on the page with the drawings.
function Page:Open()
    OpenPage(self.main)
end

--- Opens them on the list of all the options.
function Page:OpenList()
    OpenPage(self.list)
end
