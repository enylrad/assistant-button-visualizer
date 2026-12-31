-- luacheck configuration: https://luacheck.readthedocs.io/en/stable/config.html
-- Run it with tools/bin/luacheck.exe (installed by tools/setup.ps1) or `npm run lint`.
std = "lua51"
max_line_length = 120

-- .claude/worktrees/ can hold whole copies of the repository, one for each session that works on it.
exclude_files = { ".claude/worktrees/", ".release/", "node_modules/" }

ignore = {
    -- A method that does not use its object still takes it, so that it is called like the others.
    "212/self",
}

-- Globals the addon defines or changes: its command, and what the menu of addons of the minimap calls by name.
globals = {
    "AssistantButtonVisualizer_OnAddonCompartmentClick", "SLASH_ASSISTANTBUTTONVISUALIZER1", "SlashCmdList",
}

-- What the addon reads from the game. A name that is not here is a typo or a global by accident: add an API to
-- this list in the commit that starts using it, in alphabetical order.
read_globals = {
    "BackdropTemplateMixin", "C_AddOns", "C_AssistedCombat", "C_SpecializationInfo", "C_Spell", "C_Timer",
    "C_XMLUtil", "ClearCursor", "CreateFrame", "DEFAULT_CHAT_FRAME", "EventRegistry", "GetActionInfo", "GetCVar",
    "GetLocale", "GetRealmName", "InCombatLockdown", "InterfaceOptionsFrame_OpenToCategory",
    "InterfaceOptions_AddCategory", "IsInInstance", "IsMounted", "MinimalSliderWithSteppersMixin", "PickupAction",
    "Settings", "UIFrameFade", "UIFrameFadeRemoveFrame", "UIParent", "UISpecialFrames", "UnitAffectingCombat",
    "UnitCanAttack", "UnitExists", "UnitIsDeadOrGhost", "UnitName", "issecretvalue", "strtrim", "tContains",
    "tinsert", "wipe",
}

-- Translated texts are one string per line, however long.
files["Locales/"] = { max_line_length = false }
