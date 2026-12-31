--[[----------------------------------------------------------------------------
    AssistantButtonVisualizer - English strings (also the fallback for missing translations)
------------------------------------------------------------------------------]]

local _, ns = ...

ns.Locales = ns.Locales or {}

ns.Locales.enUS = {
    -- General
    CLEARED_OLD_SLOT = "removed the Assistant Button spell from action slot |cffffd200%d|r; it is not needed any more.",
    POSITION_RESET = "button moved back to the center of the screen.",
    PROFILE_COPIED = "copied the profile |cffffd200%s|r.",
    PROFILE_RESET_DONE = "the active profile was reset.",
    MOVER_HINT = "Drag to move. Right click or Escape to finish.",
    HELP_HEADER = "commands:",
    HELP_OPTIONS = "|cffffd200/abv|r - open the options",
    HELP_MOVE = "|cffffd200/abv move|r - move the button",
    HELP_RESET = "|cffffd200/abv reset|r - move the button back to the center",
    HELP_HELP = "|cffffd200/abv help|r - show this help",

    -- Options
    HEADER_LOOK = "Look",
    OPTION_size = "Size",
    TIP_size = "Side of the icon.",
    OPTION_shape = "Shape",
    TIP_shape = "Shape of the icon. The border and the flash follow it.",
    SHAPE_square = "Square",
    SHAPE_rounded = "Rounded",
    SHAPE_circle = "Circle",
    SHAPE_soft = "Soft circle",
    OPTION_border = "Border",
    TIP_border = "The action button one only exists for the square shape.",
    BORDER_none = "None",
    BORDER_thin = "Thin",
    BORDER_blizzard = "Action button",
    OPTION_cropIcon = "Crop the icon",
    TIP_cropIcon = "Removes the dark frame that the icons of the game carry.",
    OPTION_alphaCombat = "Opacity in combat",
    TIP_alphaCombat = "How visible the button is while you fight.",
    OPTION_alphaOutOfCombat = "Opacity at rest",
    TIP_alphaOutOfCombat = "How visible it is out of combat. At 0 it disappears.",
    OPTION_fade = "Fade time",
    TIP_fade = "How long it takes to appear, go or change opacity. At 0 it is immediate.",

    HEADER_SIGNALS = "Signals on the icon",
    OPTION_glow = "Flash on change",
    TIP_glow = "A short glow when the suggested spell changes.",
    OPTION_colorByState = "Color by usability",
    TIP_colorByState = "Red when too far, blue without enough power and grey when it cannot be used.",

    HEADER_VISIBILITY = "When it shows",
    OPTION_visibility = "Show the button",
    TIP_visibility = "When it can be seen.",
    VISIBILITY_ALWAYS = "Always",
    VISIBILITY_COMBAT = "In combat",
    VISIBILITY_HOSTILE = "With a hostile target",
    VISIBILITY_INSTANCE = "In instances",
    OPTION_hideMounted = "Hide while mounted",
    TIP_hideMounted = "Only out of combat.",
    OPTION_hideWithoutSuggestion = "Hide if no suggestion",
    TIP_hideWithoutSuggestion = "When off, a grey icon stays.",

    HEADER_POSITION = "Position",
    OPTION_move = "Move the button",
    TIP_move = "Closes the options and lets you drag the button. Same as /abv move, and it can also be moved in Edit Mode. While you play it cannot be dragged and clicks go through it.",
    BUTTON_move = "Move",
    OPTION_center = "Center of the screen",
    TIP_center = "Takes the button back to the center.",
    BUTTON_center = "Center",

    HEADER_PROFILE = "Active profile: %s",
    PROFILE_SHARED = "Shared",
    OPTION_mode = "Use a profile",
    TIP_mode = "When you switch, the new profile starts as a copy of the one you had.",
    PROFILE_MODE_account = "Shared by all",
    PROFILE_MODE_character = "Per character",
    PROFILE_MODE_spec = "Per specialization",
    OPTION_copy = "Copy from another",
    TIP_copy = "Replaces everything in the active profile, the position too.",
    PICK_PROFILE = "Pick a profile",
    OPTION_reset = "Start over",
    TIP_reset = "Takes the active profile back to the defaults, the position too.",
    BUTTON_reset = "Reset",

    HEADER_LANGUAGE = "Language",
    OPTION_locale = "Addon language",
    TIP_locale = "The names on this page change when the interface reloads.",
    LOCALE_auto = "Game language",
    LOCALE_enUS = "English",
    LOCALE_esES = "Español",
    RELOAD_TEXT = "The interface has to reload to change the names on the page of the options.",
    RELOAD_NOW = "Reload",
    RELOAD_LATER = "Later",

    NO_EFFECT_SOFT = "No effect: the soft circle has no border.",
    NO_EFFECT_ONLY_COMBAT = "No effect: it only shows in combat now.",
    NO_EFFECT_CENTERED = "It is already in the center.",
    NO_EFFECT_NO_PROFILES = "There is no other profile.",

    PERCENT = "%d%%",
    SECONDS = "%.1f s",
}
