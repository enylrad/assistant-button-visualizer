--[[----------------------------------------------------------------------------
    AssistantButtonVisualizer - Dialogs
    The questions that the addon asks in a small window of the game, before
    losing what a profile has.
------------------------------------------------------------------------------]]

local _, ns = ...

local Dialogs = ns:NewModule("Dialogs")
local Database = ns.Database
local L = ns.L

local CONFIRM = "ASSISTANTBUTTONVISUALIZER_CONFIRM" -- the game wants a name for each window that no other addon has

function Dialogs.DescribeProfile(name)
    return name == Database.DEFAULT_PROFILE and L["PROFILE_SHARED"] or name
end

--- Asks in a small window of the game before losing what a profile has, and calls `run` if the answer is yes.
local function Confirm(name, profile, run)
    StaticPopup_AddDefinition(CONFIRM, { -- each time, because its texts are in the language that there is now
        text = L["ASK_" .. name],
        button1 = L["YES_" .. name],
        button2 = L["ASK_CANCEL"],
        OnAccept = function()
            run()
        end,
        timeout = 0, -- it does not go away by itself
        whileDead = true,
        hideOnEscape = true,
    })
    StaticPopup_Show(CONFIRM, Dialogs.DescribeProfile(profile))
end

function Dialogs.CopyProfile(name)
    Confirm("copy", name, function()
        Database:CopyFrom(name)
        ns:Print(L["PROFILE_COPIED"], Dialogs.DescribeProfile(name))
    end)
end

function Dialogs.ResetProfile()
    Confirm("reset", Database.activeProfile, function()
        Database:ResetProfile()
        ns:Print(L["PROFILE_RESET_DONE"])
    end)
end

function Dialogs.DeleteProfile(name)
    Confirm("delete", name, function()
        Database:DeleteProfile(name)
        ns:Print(L["PROFILE_DELETED"], Dialogs.DescribeProfile(name))
    end)
end

--- The button does not move: it is the one of the window, where the place is not seen.
function Dialogs.RestoreDefaults()
    Confirm("defaults", Database.activeProfile, function()
        Database:RestoreDefaults()
    end)
end

function Dialogs:OnLogin()
    ns:RegisterMessage(ns.MESSAGES.PROFILE_CHANGED, function()
        StaticPopup_Hide(CONFIRM) -- it asked about the profile that was active, and would change this one
    end)
end
