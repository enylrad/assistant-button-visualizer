--[[----------------------------------------------------------------------------
    AssistantButtonVisualizer - Controls
    The pieces that the windows of the addon are made of. Each one has a Refresh
    that shows what the active profile has now, in the language of now.
------------------------------------------------------------------------------]]

local _, ns = ...

local Options = ns.Options
local Database = ns.Database
local Skin = ns.Skin
local L = ns.L

local Controls = {}
ns.Controls = Controls

local BUTTON_HEIGHT, BUTTON_PADDING = 24, 24
local DROPDOWN_PADDING = 40 -- the arrow, and the margin of the text
local HEADING_HEIGHT = 20
local TILE_MARGIN = 5
local TILE_HEIGHT, TILE_SLOT_TOP = 76, 2
local COMPACT_SLOT_SIZE = 40
local CHIP_HEIGHT, CHIP_PADDING, CHIP_MARGIN = 24, 20, 5
local CHECK_HEIGHT, CHECK_MARGIN, CHECK_ICON_SIZE = 62, 8, 30
local CHECK_NAME_RISE = 2 -- from the middle of the line
local CHECK_BOX, CHECK_MARK = "checkbox-minimal", "checkmark-minimal"
local LINE_HEIGHT, LINE_TEXT_WIDTH, NUMBER_WIDTH = 28, 104, 44
local SLIDER_HEIGHT = 20
local DIMMED_ALPHA = 0.35

local PLAIN_FONT, CHOSEN_FONT = "GameFontHighlightSmall", "GameFontNormalSmall" -- of what can be chosen

local NOTICE = "|cffffb070%s|r" -- orange, as what does not work

Controls.TITLE_HEIGHT = 22 -- of a window
local CLOSE_BUTTON_SIZE, CLOSE_BUTTON_RISE = 28, 3 -- as in the windows of the game
local BACKGROUND = "Interface\\FrameGeneral\\UI-Background-Rock" -- a tile, the one of the windows of the game
local BACKGROUND_LEFT, BACKGROUND_RIGHT, BACKGROUND_BOTTOM = 6, 2, 2 -- what the frame of the game leaves

--- Creates a hidden window as the ones of the game, which can be dragged from anywhere that does nothing else.
--- @param close function what its cross does
--- @param name string|nil a global one, which the game asks for to close it with Escape
function Controls.CreateWindow(width, height, close, name)
    local frame = CreateFrame("Frame", name, UIParent, "DefaultPanelBaseTemplate")
    frame:Hide()
    frame:SetSize(width, height)
    frame:SetFrameStrata("HIGH")
    frame:SetToplevel(true) -- a click brings it over the options of the game
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function()
        frame:StartMoving()
    end)
    frame:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
    end)
    frame.TitleContainer.TitleText:SetText(ns.title)

    local background = frame:CreateTexture(nil, "BACKGROUND")
    background:SetTexture(BACKGROUND, "REPEAT", "REPEAT")
    background:SetHorizTile(true)
    background:SetVertTile(true)
    background:SetPoint("TOPLEFT", BACKGROUND_LEFT, -Controls.TITLE_HEIGHT)
    background:SetPoint("BOTTOMRIGHT", -BACKGROUND_RIGHT, BACKGROUND_BOTTOM)

    local cross = CreateFrame("Button", nil, frame, "UIPanelCloseButtonNoScripts")
    cross:SetSize(CLOSE_BUTTON_SIZE, CLOSE_BUTTON_SIZE)
    cross:SetPoint("TOPRIGHT", 0, CLOSE_BUTTON_RISE)
    cross:SetScript("OnClick", close)
    return frame
end

function Controls.CreateText(parent, font)
    return parent:CreateFontString(nil, "ARTWORK", font)
end

--- Returns the line that says why there are no suggestions, or nil when there is nothing to say.
function Controls.DescribeObstacle()
    local reason = ns.Assist:GetObstacle()
    return reason and NOTICE:format(L["NO_SUGGESTIONS_WHY"]:format(reason)) or nil
end

--- Creates the text that says why there are no suggestions, as many lines as it needs.
function Controls.CreateNotice(parent, width)
    local notice = Controls.CreateText(parent, "GameFontHighlightSmall")
    notice:SetWidth(width)
    notice:SetJustifyH("LEFT")
    --- Returns how much it takes up: nothing when there is nothing to say.
    function notice.Refresh()
        local text = Controls.DescribeObstacle()
        notice:SetText(text or "")
        return text and notice:GetStringHeight() or 0
    end
    return notice
end

--- Creates a red button of the game, as wide as its text needs.
--- @param isDead function|nil whether it cannot be used now
function Controls.CreateButton(parent, textKey, onClick, isDead)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetScript("OnClick", onClick)
    function button.Refresh()
        button:SetText(L[textKey])
        button:SetSize(button:GetTextWidth() + BUTTON_PADDING, BUTTON_HEIGHT)
        button:SetEnabled(isDead == nil or not isDead())
    end
    return button
end

--- Creates a list of the game with what an option can be, which is made anew each time it is opened. It is as wide as
--- its text needs.
--- @param textKey string the key of its text, which takes the name of what is chosen now
--- @param choose function(value) what to do when the player chooses one
function Controls.CreateDropdown(parent, option, textKey, getChosen, choose)
    local dropdown = CreateFrame("DropdownButton", nil, parent, "WowStyle1DropdownTemplate")
    dropdown.resizeToText, dropdown.resizeToTextPadding = true, DROPDOWN_PADDING -- the template asks for them
    local function IsChosen(value)
        return getChosen() == value
    end
    dropdown:SetupMenu(function(_, menu)
        for _, value in ipairs(option.choices) do
            menu:CreateRadio(L[option.textPrefix .. value], IsChosen, choose, value)
        end
    end)
    function dropdown.Refresh()
        dropdown:OverrideText(L[textKey]:format(L[option.textPrefix .. getChosen()]))
    end
    return dropdown
end

local function SetDead(button, isDead)
    button:SetEnabled(not isDead)
    button:SetAlpha(isDead and DIMMED_ALPHA or 1)
end

--- Creates the name of what is under it, with a line to the end of the width.
function Controls.CreateHeading(parent, width, textKey)
    local heading = CreateFrame("Frame", nil, parent)
    heading:SetSize(width, HEADING_HEIGHT)
    local text = Controls.CreateText(heading, "GameFontNormal")
    text:SetPoint("LEFT")
    Skin.AddHeadingLine(heading, text)
    function heading.Refresh()
        text:SetText(L[textKey])
    end
    return heading
end

--- Creates a button that stays lit while it is the chosen one: a slot if it has a picture, or a silver button.
--- @param choice table { text, choose, isChosen, isDead }: the key of its text, what a click does, whether it is
---   chosen now, and whether it cannot be chosen now. Its `picture`, if it has one: see CreatePicture
--- @param slotSize number|nil the size of the slot of its picture
function Controls.CreateChoice(parent, choice, slotSize)
    local button
    if choice.picture then
        button = CreateFrame("Button", nil, parent)
        button.picture = Controls.CreatePicture(button, choice.picture, slotSize)
        button.mark = button.picture.mark
    else
        button = Skin.CreateButton(parent)
    end
    button.label = Controls.CreateText(button, PLAIN_FONT)
    button.label:SetPoint("CENTER")
    button:SetScript("OnClick", choice.choose)
    function button.Refresh()
        local isChosen = choice.isChosen()
        button.mark:SetShown(isChosen)
        button.label:SetFontObject(isChosen and CHOSEN_FONT or PLAIN_FONT)
        button.label:SetText(L[choice.text])
        SetDead(button, choice.isDead ~= nil and choice.isDead())
    end
    return button
end

--- Creates choices that are only a text, in lines, as many in each one as there is room for.
--- @param choices table a list of what CreateChoice takes
function Controls.CreateChips(parent, width, choices)
    local group = CreateFrame("Frame", nil, parent)
    group:SetSize(width, CHIP_HEIGHT)
    local chips = {}
    for i, choice in ipairs(choices) do
        chips[i] = Controls.CreateChoice(group, choice)
    end
    function group.Refresh()
        local x, y = 0, 0
        for _, chip in ipairs(chips) do
            chip.Refresh()
            local chipWidth = chip.label:GetStringWidth() + CHIP_PADDING
            if x > 0 and x + chipWidth > width then
                x, y = 0, y + CHIP_HEIGHT + CHIP_MARGIN
            end
            chip:SetSize(chipWidth, CHIP_HEIGHT)
            chip:SetPoint("TOPLEFT", x, -y)
            x = x + chipWidth + CHIP_MARGIN
        end
    end
    return group
end

--- Draws a slot with a picture of the button, or of something else. The caller puts it in its place.
--- @param picture table { icon } the file of an icon, or { draw, setSpell }: draw(look) draws the button, and
---   setSpell(look, texture) gives it an icon, if it is not as usual
--- @param size number|nil the size of the slot, if it is not as usual
function Controls.CreatePicture(parent, picture, size)
    local slot = Skin.CreateSlot(parent, size or Skin.SLOT_SIZE, picture.icon)
    if picture.icon then
        return slot
    end
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetPoint("CENTER", slot)
    local look = ns.Look.Create(frame)
    function slot.Refresh()
        picture.draw(look)
    end
    function slot.SetSpell(texture)
        local setSpell = picture.setSpell or look.SetSpell
        setSpell(look, texture)
    end
    return slot
end

--- Gives a line the Refresh of its pictures, and SetSpell, which puts the icon of a spell in each one that has it.
local function AddPictures(line, pictures, refresh)
    function line.Refresh()
        refresh()
        for _, picture in ipairs(pictures) do
            if picture.Refresh then
                picture.Refresh()
            end
        end
    end
    function line.SetSpell(texture)
        for _, picture in ipairs(pictures) do
            if picture.SetSpell then
                picture.SetSpell(texture)
            end
        end
    end
end

--- Shows a text beside a frame while the mouse is on it, also if it cannot be clicked.
local function AddTooltip(button, textKey)
    button:SetMotionScriptsWhileDisabled(true)
    button:SetScript("OnEnter", function()
        GameTooltip:SetOwner(button, "ANCHOR_TOP")
        GameTooltip:SetText(L[textKey])
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
end

--- Creates a line of choices with a picture each, as wide as `width` between all of them.
--- @param choices table a list of what CreateChoice takes, each one with its picture
--- @param isCompact boolean|nil whether the text of each one is only seen under the mouse
function Controls.CreateTiles(parent, width, choices, isCompact)
    local line = CreateFrame("Frame", nil, parent)
    local height = isCompact and COMPACT_SLOT_SIZE or TILE_HEIGHT
    line:SetSize(width, height)
    local tileWidth = (width - (#choices - 1) * TILE_MARGIN) / #choices
    local tiles, pictures = {}, {}
    for i, choice in ipairs(choices) do
        local tile = Controls.CreateChoice(line, choice, isCompact and COMPACT_SLOT_SIZE or nil)
        tile:SetSize(tileWidth, height)
        tile:SetPoint("LEFT", (i - 1) * (tileWidth + TILE_MARGIN), 0)
        tiles[i] = tile
        pictures[i] = tile.picture
        if isCompact then
            tile.picture:SetPoint("CENTER")
            tile.label:Hide()
            AddTooltip(tile, choice.text)
        else
            tile.picture:SetPoint("TOP", 0, -TILE_SLOT_TOP)
            tile.label:ClearAllPoints()
            tile.label:SetPoint("BOTTOM", 0, TILE_MARGIN)
        end
    end
    AddPictures(line, pictures, function()
        for _, tile in ipairs(tiles) do
            tile.Refresh()
        end
    end)
    return line
end

--- Creates the line of an option of the profile that is yes or no: its picture, its name, what it does and its mark. A
--- click anywhere on it changes it.
--- @param picture table see CreatePicture
--- @param onChange function what to do after the player changes it
function Controls.CreateCheck(parent, width, name, picture, onChange)
    local line = CreateFrame("Button", nil, parent)
    line:SetSize(width, CHECK_HEIGHT)
    Skin.DressRow(line)
    local image = Controls.CreatePicture(line, picture)
    image:SetPoint("LEFT", CHECK_MARGIN, 0)

    local textLeft = Skin.SLOT_SIZE + 2 * CHECK_MARGIN
    local text = Controls.CreateText(line, "GameFontHighlight")
    text:SetPoint("BOTTOMLEFT", line, "LEFT", textLeft, CHECK_NAME_RISE)
    local tip = Controls.CreateText(line, "GameFontDisableSmall")
    tip:SetPoint("TOPLEFT", line, "LEFT", textLeft, 0)
    tip:SetWidth(width - textLeft - CHECK_ICON_SIZE - 2 * CHECK_MARGIN)
    tip:SetJustifyH("LEFT")

    local box = line:CreateTexture(nil, "ARTWORK", nil, 1)
    box:SetAtlas(CHECK_BOX)
    box:SetSize(CHECK_ICON_SIZE, CHECK_ICON_SIZE)
    box:SetPoint("RIGHT", -CHECK_MARGIN, 0)
    line.mark = line:CreateTexture(nil, "ARTWORK", nil, 2)
    line.mark:SetAtlas(CHECK_MARK)
    line.mark:SetAllPoints(box)

    line:SetScript("OnClick", function()
        Database:Set(name, not ns.settings[name])
        onChange()
    end)
    AddPictures(line, { image }, function()
        text:SetText(L["OPTION_" .. name])
        tip:SetText(L["TIP_" .. name])
        line.mark:SetShown(ns.settings[name])
        SetDead(line, not Options.HasEffect(name, ns.settings))
    end)
    return line
end

--- Creates the line of an option of the profile that is a number.
--- @param onChange function what to do after the player changes it
function Controls.CreateSlider(parent, width, name, describe, onChange)
    local option = Options.PROFILE[name]
    local line = CreateFrame("Frame", nil, parent)
    line:SetSize(width, LINE_HEIGHT)
    local text = Controls.CreateText(line, "GameFontHighlight")
    text:SetPoint("LEFT")
    local slider = CreateFrame("Frame", nil, line, "MinimalSliderWithSteppersTemplate")
    slider:SetSize(width - LINE_TEXT_WIDTH - NUMBER_WIDTH, SLIDER_HEIGHT)
    slider:SetPoint("LEFT", LINE_TEXT_WIDTH, 0)
    slider:Init(ns.settings[name], option.min, option.max, (option.max - option.min) / option.step, {
        [MinimalSliderWithSteppersMixin.Label.Right] = describe,
    })
    local isRefreshing = false -- the slider says the same of a change of the player and of one of ours
    slider:RegisterCallback(MinimalSliderWithSteppersMixin.Event.OnValueChanged, function(_, value)
        if not isRefreshing then
            Database:Set(name, value)
            onChange()
        end
    end, slider)
    function line.Refresh()
        text:SetText(L["SLIDER_" .. name])
        isRefreshing = true
        slider:SetValue(ns.settings[name])
        slider:FormatValue(ns.settings[name]) -- in the language of now, also if the number is the same
        isRefreshing = false
        local hasEffect = Options.HasEffect(name, ns.settings)
        slider:SetEnabled(hasEffect)
        line:SetAlpha(hasEffect and 1 or DIMMED_ALPHA)
    end
    return line
end
