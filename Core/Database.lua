--[[----------------------------------------------------------------------------
    AssistantButtonVisualizer - Database
    Owns the account-wide saved variable AssistantButtonVisualizerDB and the
    profiles stored in it.

    Layout:
      AssistantButtonVisualizerDB = {
          schema   = <number>, -- shape of the data, see MIGRATIONS
          global   = { ... },                     -- see Options.GLOBAL
          profiles = { [name] = { ... } },        -- see Options.PROFILE
          chars    = { ["Name-Realm"] = { ... } }, -- see Options.CHARACTER
      }

    Each character picks how its profile is chosen (mode):
      account    one profile shared by every character ("Default")
      character  one profile per character ("Name-Realm")
      spec       one profile per specialization ("Name-Realm - Spec"); a
                 character without one uses the character profile

    Versions before 2.0 kept one set of settings (and up to 1.1.x at the top
    level of the table); they become the "Default" profile.
------------------------------------------------------------------------------]]

local _, ns = ...

local Database = ns:NewModule("Database")
local Client = ns.Client
local Options = ns.Options
local History = ns.History

local FIRST_SCHEMA = 1 -- what 1.x saved, also when it wrote no number

Database.DEFAULT_PROFILE = "Default"

local DECIMALS = 2 -- a slider of the game gives 0.6000000238 for 0.6
local POSITION = { "point", "relativePoint", "x", "y" } -- the options that say where the button is

-- Action slot 1.x used when none was saved.
local LEGACY_DEFAULT_SLOT = 88

local LEGACY_KEYS = { "point", "relativePoint", "x", "y", "locked", "visibility", "alpha", "size", "slot" }

--------------------------------------------------------------------------------
-- Migrations
--------------------------------------------------------------------------------

--- Turns the settings of 1.x into the "Default" profile, and keeps the action
--- slot 1.x used, so the spell left there can be removed.
local function MigrateFromV1(db)
    local old = type(db.settings) == "table" and db.settings or {}
    -- 1.1.x stored the settings at the top level of the table.
    for _, key in ipairs(LEGACY_KEYS) do
        if db[key] ~= nil then
            if old[key] == nil then
                old[key] = db[key]
            end
            db[key] = nil
        end
    end

    local profile = {}
    for _, key in ipairs({
        "point",
        "relativePoint",
        "x",
        "y",
        "size",
        "locked",
        "visibility",
        "hideMounted",
        "colorByState",
    }) do
        profile[key] = old[key]
    end
    if old.alpha then
        profile.alphaCombat = old.alpha
        profile.alphaOutOfCombat = old.alpha
    end
    -- 1.x showed a placeholder when there was nothing to mirror.
    profile.hideWithoutSuggestion = false

    db.global = { locale = old.locale }
    db.profiles = { [Database.DEFAULT_PROFILE] = profile }
    db.settings = nil
    Database.legacySlot = tonumber(old.slot) or LEGACY_DEFAULT_SLOT
end

--- Up to 2.0 the button could be locked, so that clicks went through it. Now they always do.
local function ForgetLock(db)
    for _, profile in pairs(type(db.profiles) == "table" and db.profiles or {}) do
        if type(profile) == "table" then
            profile.locked = nil
        end
    end
end

-- Changes of the shape of the saved data, in order, as { version = <schema it leaves>, run = function(db) }. Each one
-- runs once, before anything reads the data. One that was published is never edited: another change is another entry.
Database.MIGRATIONS = {
    { version = 2, run = MigrateFromV1 },
    { version = 3, run = ForgetLock },
}

--- Brings the saved data to the newest shape. What a later version saved keeps its number, so that its changes are not
--- made again when the player goes back to that version.
local function Migrate(db)
    if type(db.schema) ~= "number" then
        db.schema = FIRST_SCHEMA
    end
    for _, migration in ipairs(Database.MIGRATIONS) do
        if db.schema < migration.version then
            migration.run(db)
            db.schema = migration.version
        end
    end
end

local function SanitizeGlobal(global)
    -- Settings of the action slot method, which development builds of 2.0 had.
    global.source = nil
    global.slot = nil
end

--------------------------------------------------------------------------------
-- Profiles
--------------------------------------------------------------------------------

local function GetCharacter()
    local chars = ns.db.chars
    local key = Client.GetCharacterKey()
    if type(chars[key]) ~= "table" then
        chars[key] = {}
    end
    return Options.Correct(Options.CHARACTER, chars[key]), key
end

--- Returns the name of the profile the current character should use.
function Database:ResolveProfileName()
    local char, key = GetCharacter()
    if char.mode == "character" then
        return key
    elseif char.mode == "spec" then
        local spec = Client.GetSpecName()
        return spec and (key .. " - " .. spec) or key
    end
    return self.DEFAULT_PROFILE
end

--- Returns the profile mode of the current character.
function Database:GetMode()
    return (GetCharacter()).mode
end

--- Makes `name` the active profile, creating it as a copy of the previous
--- one (so switching mode keeps the current look) when it does not exist.
local function Activate(name)
    local profiles = ns.db.profiles
    if type(profiles[name]) ~= "table" then
        profiles[name] = ns.DeepCopy(ns.settings or {})
    end
    local profile = Options.Correct(Options.PROFILE, profiles[name])
    local changed = ns.settings ~= profile
    ns.settings = profile
    Database.activeProfile = name
    if changed then
        History:Clear() -- it was about the other one
        ns:SendMessage(ns.MESSAGES.PROFILE_CHANGED, name)
    end
end

--- Re-resolves the active profile (after a mode or specialization change).
function Database:Refresh()
    Activate(self:ResolveProfileName())
end

--- Changes how the current character picks its profile.
function Database:SetMode(mode)
    if not tContains(Options.CHARACTER.mode.choices, mode) then
        return
    end
    GetCharacter().mode = mode
    self:Refresh()
end

--- Returns the names of every stored profile, sorted.
function Database:GetProfileNames()
    local names = {}
    for name in pairs(ns.db.profiles) do
        names[#names + 1] = name
    end
    table.sort(names)
    return names
end

--- Changes an option of the active profile, as a control of the game gives its value.
function Database:Set(name, value)
    if type(value) == "number" then
        value = ns.Round(value, DECIMALS)
    end
    if ns.settings[name] ~= value then
        History:Add({ [name] = ns.settings[name] }, type(value) == "number" and name or nil)
        ns.settings[name] = value
        ns:SendMessage(ns.MESSAGES.SETTINGS_CHANGED)
    end
end

--- Keeps what the options of the active profile were, if they are not the same now.
local function Remember(before)
    local values = {}
    for name, value in pairs(before) do
        if ns.settings[name] ~= value then
            values[name] = value
        end
    end
    if next(values) ~= nil then
        History:Add(values)
    end
end

--- Changes some options of the active profile at once.
function Database:SetAll(values)
    local before = ns.DeepCopy(ns.settings)
    for name, value in pairs(values) do
        ns.settings[name] = value
    end
    Remember(before)
    ns:SendMessage(ns.MESSAGES.SETTINGS_CHANGED)
end

--- Changes every option of the active profile. What `values` lacks takes its default.
function Database:Replace(values)
    local before = ns.DeepCopy(ns.settings)
    local copy = ns.DeepCopy(values)
    wipe(ns.settings)
    for key, value in pairs(copy) do
        ns.settings[key] = value
    end
    Options.Correct(Options.PROFILE, ns.settings)
    Remember(before)
    ns:SendMessage(ns.MESSAGES.PROFILE_CHANGED, self.activeProfile)
end

function Database:CanUndo()
    return not History:IsEmpty()
end

--- Takes back the last change of the options of the active profile.
function Database:Undo()
    local values = History:Take()
    if values then
        for name, value in pairs(values) do
            ns.settings[name] = value
        end
        ns:SendMessage(ns.MESSAGES.PROFILE_CHANGED, self.activeProfile)
    end
end

--- Copies another profile into the active one.
function Database:CopyFrom(name)
    local source = ns.db.profiles[name]
    if type(source) == "table" and name ~= self.activeProfile then
        self:Replace(source)
    end
end

--- Returns a copy of a saved profile, with a value in every option.
function Database:GetProfile(name)
    return Options.Correct(Options.PROFILE, ns.DeepCopy(ns.db.profiles[name]))
end

--- Restores the defaults of the active profile, and leaves the button where it is.
function Database:RestoreDefaults()
    local place = {}
    for _, name in ipairs(POSITION) do
        place[name] = ns.settings[name]
    end
    self:Replace(place)
end

--- Restores the defaults of the active profile, also the place of the button.
function Database:ResetProfile()
    self:Replace({})
end

--- Returns the names of the profiles that can be deleted, sorted: neither the active one nor the shared one, which is
--- what a character without a profile of its own starts from.
function Database:GetDeletableProfiles()
    local names = {}
    for _, name in ipairs(self:GetProfileNames()) do
        if name ~= self.activeProfile and name ~= self.DEFAULT_PROFILE then
            names[#names + 1] = name
        end
    end
    return names
end

--- Deletes a profile for good. A character that used it starts again from a copy of the shared one.
function Database:DeleteProfile(name)
    if not tContains(self:GetDeletableProfiles(), name) then
        return
    end
    ns.db.profiles[name] = nil
    ns:SendMessage(ns.MESSAGES.PROFILE_DELETED, name)
end

--- Returns whether the button is in the center of the screen.
function Database:IsCentered()
    for _, name in ipairs(POSITION) do
        if ns.settings[name] ~= Options.PROFILE[name].default then
            return false
        end
    end
    return true
end

--- Moves the button back to the center of the screen.
function Database:ResetPosition()
    for _, name in ipairs(POSITION) do
        ns.settings[name] = Options.PROFILE[name].default
    end
    ns:SendMessage(ns.MESSAGES.POSITION_CHANGED)
end

--------------------------------------------------------------------------------
-- Lifecycle
--------------------------------------------------------------------------------

function Database:OnInitialize()
    local db = _G.AssistantButtonVisualizerDB
    if type(db) ~= "table" then
        db = { schema = self.MIGRATIONS[#self.MIGRATIONS].version }
        _G.AssistantButtonVisualizerDB = db
    end
    Migrate(db)
    db.global = Options.Correct(Options.GLOBAL, type(db.global) == "table" and db.global or {})
    SanitizeGlobal(db.global)
    db.profiles = type(db.profiles) == "table" and db.profiles or {}
    db.chars = type(db.chars) == "table" and db.chars or {}

    ns.db = db
    ns.global = db.global
    -- Until the character is known, the shared profile is active.
    Activate(self.DEFAULT_PROFILE)
    ns:SetLocale(db.global.locale)
end

function Database:OnLogin()
    -- The character name and specialization are only known at login.
    self:Refresh()
    local function Refresh()
        if self:GetMode() == "spec" then
            self:Refresh()
        end
    end
    ns:RegisterEvent("PLAYER_SPECIALIZATION_CHANGED", function(_, unit)
        if unit == nil or unit == "player" then
            Refresh()
        end
    end)
    ns:RegisterEvent("ACTIVE_TALENT_GROUP_CHANGED", Refresh)
end
