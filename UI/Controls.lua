--[[----------------------------------------------------------------------------
    AssistantButtonVisualizer - Controls
    The pieces that the windows of the addon are made of. Each one has a Refresh
    that shows what the active profile has now, in the language of now.
------------------------------------------------------------------------------]]

local _, ns = ...

local Options = ns.Options
local Database = ns.Database
local L = ns.L

local Controls = {}
ns.Controls = Controls

local BUTTON_HEIGHT, BUTTON_PADDING = 24, 24
local EDGE_WIDTH = 1
local TILE_MARGIN = 5
local PICTURE_SIZE = 50
local TILE_HEIGHT = 76
local COMPACT_HEIGHT, COMPACT_TEXT_HEIGHT = 40, 26
local CHIP_HEIGHT, CHIP_PADDING, CHIP_MARGIN = 24, 20, 5
local CHECK_HEIGHT, CHECK_MARGIN, CHECK_ICON_SIZE = 62, 8, 30
local CHECK_NAME_RISE = 2 -- from the middle of the line
local CHECK_BOX, CHECK_MARK = "Interface\\Buttons\\UI-CheckBox-Up", "Interface\\Buttons\\UI-CheckBox-Check"
local LINE_HEIGHT, LINE_TEXT_WIDTH, NUMBER_WIDTH = 28, 104, 44
local SLIDER_HEIGHT = 20
local DIMMED_ALPHA = 0.35

-- The edge, the fill and the font of what can be chosen, as it is and while it is the chosen one.
local PLAIN = { edge = { 0.44, 0.4, 0.35 }, fill = { 0.13, 0.11, 0.1 }, font = "GameFontHighlightSmall" }
local CHOSEN = { edge = { 1, 0.82, 0 }, fill = { 0.29, 0.23, 0.06 }, font = "GameFontNormalSmall" }
local LIT = { 1, 1, 1, 0.08 } -- over the one that the mouse is on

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

--- Draws the edge and the fill of a frame. Returns the function that gives them their colors, which are others for
--- what is chosen.
function Controls.Dress(frame)
    local edge = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
    edge:SetAllPoints()
    local fill = frame:CreateTexture(nil, "BACKGROUND", nil, 2)
    fill:SetPoint("TOPLEFT", EDGE_WIDTH, -EDGE_WIDTH)
    fill:SetPoint("BOTTOMRIGHT", -EDGE_WIDTH, EDGE_WIDTH)
    local light = frame:CreateTexture(nil, "HIGHLIGHT")
    light:SetAllPoints()
    light:SetColorTexture(unpack(LIT))
    return function(isChosen)
        local colors = isChosen and CHOSEN or PLAIN
        edge:SetColorTexture(unpack(colors.edge))
        fill:SetColorTexture(unpack(colors.fill))
    end
end

local function SetDead(button, isDead)
    button:SetEnabled(not isDead)
    button:SetAlpha(isDead and DIMMED_ALPHA or 1)
end

--- Creates a button that stays lit while it is the chosen one.
--- @param choice table { text, choose, isChosen, isDead }: the key of its text, what a click does, whether it is
---   chosen now, and whether it cannot be chosen now
function Controls.CreateChoice(parent, choice)
    local button = CreateFrame("Button", nil, parent)
    local paint = Controls.Dress(button)
    button.label = Controls.CreateText(button, PLAIN.font)
    button.label:SetPoint("CENTER")
    button:SetScript("OnClick", choice.choose)
    function button.Refresh()
        local isChosen = choice.isChosen()
        paint(isChosen)
        button.label:SetFontObject((isChosen and CHOSEN or PLAIN).font)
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

--- Creates a picture of the button, or of something else. Its center is where the caller puts it.
--- @param picture table { icon } the file of an icon, or { draw, setSpell }: draw(look) draws the button, and
---   setSpell(look, texture) gives it an icon, if it is not as usual
function Controls.CreatePicture(parent, picture)
    local frame = CreateFrame("Frame", nil, parent)
    if picture.icon then
        frame:SetSize(PICTURE_SIZE, PICTURE_SIZE)
        local image = frame:CreateTexture(nil, "ARTWORK")
        image:SetAllPoints()
        image:SetTexture(picture.icon)
        return frame
    end
    local look = ns.Look.Create(frame)
    function frame.Refresh()
        picture.draw(look)
    end
    function frame.SetSpell(texture)
        local setSpell = picture.setSpell or look.SetSpell
        setSpell(look, texture)
    end
    return frame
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
--- @param choices table a list of what CreateChoice takes, each one with its `picture`: see CreatePicture. Without one,
---   it is only its text
--- @param isCompact boolean|nil whether the text of the ones with a picture is only seen under the mouse
function Controls.CreateTiles(parent, width, choices, isCompact)
    local line = CreateFrame("Frame", nil, parent)
    local compactHeight = choices[1].picture and COMPACT_HEIGHT or COMPACT_TEXT_HEIGHT
    local height = isCompact and compactHeight or TILE_HEIGHT
    line:SetSize(width, height)
    local tileWidth = (width - (#choices - 1) * TILE_MARGIN) / #choices
    local tiles, pictures = {}, {}
    for i, choice in ipairs(choices) do
        local tile = Controls.CreateChoice(line, choice)
        tile:SetSize(tileWidth, height)
        tile:SetPoint("LEFT", (i - 1) * (tileWidth + TILE_MARGIN), 0)
        tiles[i] = tile
        if choice.picture then
            local picture = Controls.CreatePicture(tile, choice.picture)
            pictures[i] = picture
            if isCompact then
                picture:SetPoint("CENTER")
                tile.label:Hide()
                AddTooltip(tile, choice.text)
            else
                picture:SetPoint("CENTER", tile, "TOP", 0, -(TILE_MARGIN + PICTURE_SIZE / 2))
                tile.label:ClearAllPoints()
                tile.label:SetPoint("BOTTOM", 0, TILE_MARGIN)
            end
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
    local paint = Controls.Dress(line)
    local image = Controls.CreatePicture(line, picture)
    image:SetPoint("CENTER", line, "LEFT", CHECK_MARGIN + PICTURE_SIZE / 2, 0)

    local textLeft = PICTURE_SIZE + 2 * CHECK_MARGIN
    local text = Controls.CreateText(line, "GameFontHighlight")
    text:SetPoint("BOTTOMLEFT", line, "LEFT", textLeft, CHECK_NAME_RISE)
    local tip = Controls.CreateText(line, "GameFontDisableSmall")
    tip:SetPoint("TOPLEFT", line, "LEFT", textLeft, 0)
    tip:SetWidth(width - textLeft - CHECK_ICON_SIZE - 2 * CHECK_MARGIN)
    tip:SetJustifyH("LEFT")

    local box = line:CreateTexture(nil, "ARTWORK", nil, 1)
    box:SetTexture(CHECK_BOX)
    box:SetSize(CHECK_ICON_SIZE, CHECK_ICON_SIZE)
    box:SetPoint("RIGHT", -CHECK_MARGIN, 0)
    line.mark = line:CreateTexture(nil, "ARTWORK", nil, 2)
    line.mark:SetTexture(CHECK_MARK)
    line.mark:SetAllPoints(box)

    line:SetScript("OnClick", function()
        Database:Set(name, not ns.settings[name])
        onChange()
    end)
    AddPictures(line, { image }, function()
        paint(false)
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
