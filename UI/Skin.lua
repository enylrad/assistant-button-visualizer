--[[----------------------------------------------------------------------------
    AssistantButtonVisualizer - Skin
    The art that the windows of the addon are dressed with. All of it is of the
    game, and asked for by its name: the slots of the action bars, the lines and
    the lists of its options, its silver buttons and the frame of its panels.
------------------------------------------------------------------------------]]

local _, ns = ...

local SLOT, SLOT_BACKGROUND = "UI-HUD-ActionBar-IconFrame", "UI-HUD-ActionBar-IconFrame-Background"
local SLOT_LIGHT = "UI-HUD-ActionBar-IconFrame-Mouseover"
local SLOT_MASK = "UI-HUD-ActionBar-IconFrame-Mask"
local SLOT_MASK_SCALE = 76 / 52 -- the mask has a margin: the game gives it 76 on a button of 52
local GLOW, GLOW_SCALE = "Interface\\Buttons\\UI-ActionButton-Border", 62 / 36 -- the same, on a button of 36
local GOLD = { 1, 0.82, 0 }

local LINE = "Options_HorizontalDivider"
local HEADING_LINE_MARGIN = 10
local ROW_LINE_ALPHA = 0.5
local ROW_LIGHT, ROW_CHOSEN = "Options_List_Hover", "Options_List_Active"

local BUTTON_CHOSEN = "Interface\\Buttons\\UI-Silver-Button-Select"
local BUTTON_CHOSEN_DROP = 3 -- the light of the game is that much over the middle of its image

local Skin = {}
ns.Skin = Skin

Skin.SLOT_SIZE = 54
Skin.SLOT_ROOM = 46 -- what is seen inside the frame of a slot of that size

local function AddAtlas(frame, layer, atlas, subLevel)
    local texture = frame:CreateTexture(nil, layer, nil, subLevel)
    texture:SetAtlas(atlas)
    return texture
end

--- Draws a slot of the action bars on a frame, which lights up when the mouse is on that frame.
--- @param icon string|nil the file of the icon that fills it
--- @return table slot what is placed, with a `mark` that is shown when it is the chosen one
function Skin.CreateSlot(frame, size, icon)
    local slot = AddAtlas(frame, "BACKGROUND", SLOT_BACKGROUND)
    slot:SetSize(size, size)
    if icon then
        local image = frame:CreateTexture(nil, "ARTWORK")
        image:SetTexture(icon)
        image:SetAllPoints(slot)
        local mask = frame:CreateMaskTexture()
        mask:SetAtlas(SLOT_MASK)
        mask:SetSize(size * SLOT_MASK_SCALE, size * SLOT_MASK_SCALE)
        mask:SetPoint("CENTER", slot)
        image:AddMaskTexture(mask)
    end
    AddAtlas(frame, "OVERLAY", SLOT):SetAllPoints(slot)
    AddAtlas(frame, "HIGHLIGHT", SLOT_LIGHT):SetAllPoints(slot)

    slot.mark = frame:CreateTexture(nil, "OVERLAY", nil, 1)
    slot.mark:SetTexture(GLOW)
    slot.mark:SetVertexColor(unpack(GOLD))
    slot.mark:SetBlendMode("ADD")
    slot.mark:SetSize(size * GLOW_SCALE, size * GLOW_SCALE)
    slot.mark:SetPoint("CENTER", slot)
    slot.mark:Hide()
    return slot
end

--- Creates a silver button of the game, with a `mark` that is shown when it is the chosen one.
function Skin.CreateButton(parent)
    local button = CreateFrame("Button", nil, parent, "UIMenuButtonStretchTemplate")
    button.mark = button:CreateTexture(nil, "OVERLAY")
    button.mark:SetTexture(BUTTON_CHOSEN)
    button.mark:SetVertexColor(unpack(GOLD))
    button.mark:SetBlendMode("ADD")
    button.mark:SetPoint("TOPLEFT", 0, -BUTTON_CHOSEN_DROP)
    button.mark:SetPoint("BOTTOMRIGHT", 0, -BUTTON_CHOSEN_DROP)
    return button
end

--- Dresses a frame as a row of a list of the game, with a line under it.
--- @return table mark what is shown when it is the chosen one
function Skin.DressRow(frame)
    local mark = AddAtlas(frame, "BACKGROUND", ROW_CHOSEN)
    mark:SetAllPoints()
    mark:Hide()
    AddAtlas(frame, "HIGHLIGHT", ROW_LIGHT):SetAllPoints()
    local line = frame:CreateTexture(nil, "BORDER")
    line:SetAtlas(LINE, true)
    line:SetAlpha(ROW_LINE_ALPHA)
    line:SetPoint("BOTTOMLEFT")
    line:SetPoint("BOTTOMRIGHT")
    return mark
end

--- Draws the line of the options of the game from a text to the end of its frame. Both have the same middle.
function Skin.AddHeadingLine(frame, text)
    local line = frame:CreateTexture(nil, "ARTWORK")
    line:SetAtlas(LINE, true)
    line:SetPoint("LEFT", text, "RIGHT", HEADING_LINE_MARGIN, 0)
    line:SetPoint("RIGHT")
end

--- Creates the sunken panel where the windows of the game have what matters. It is drawn behind what `parent` has.
function Skin.CreateInset(parent)
    return CreateFrame("Frame", nil, parent, "InsetFrameTemplate")
end
