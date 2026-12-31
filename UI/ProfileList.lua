--[[----------------------------------------------------------------------------
    AssistantButtonVisualizer - ProfileList
    The saved profiles, each one with the button as it has it, and what can be
    done with it. A player with many characters has many, so the list scrolls.
------------------------------------------------------------------------------]]

local _, ns = ...

local Controls = ns.Controls
local Database = ns.Database
local Dialogs = ns.Dialogs
local Options = ns.Options
local Skin = ns.Skin
local L = ns.L

local ProfileList = {}
ns.ProfileList = ProfileList

local ROW_HEIGHT, ROW_MARGIN = 62, 6
local SCROLL_BAR_MARGIN, SCROLL_BAR_WIDTH = 6, 8 -- the width is the one that the game gives it
local MARGIN = 8
local PICTURE_SCALE = 0.55 -- of the size of the button, so that the largest ones are seen larger here too
local SMALLEST_PICTURE = 24
local BUTTON_MARGIN = 4
local BUTTONS_ROOM = 160 -- the two of a row, in the longest language
local NAME_LINES = 2 -- the one of a specialization has also the character and the realm

--- Creates what a row has. The game uses the same row for one profile and for another while the list scrolls, so
--- everything asks for row.name.
local function CreateRow(row, width)
    local mark = Skin.DressRow(row)
    row.picture = Controls.CreatePicture(row, {
        draw = function(look)
            local size = ns.Clamp(row.profile.size * PICTURE_SCALE, SMALLEST_PICTURE, Skin.SLOT_ROOM)
            look:Apply(row.profile, size)
        end,
    })
    row.picture:SetPoint("LEFT", MARGIN, 0)

    local textLeft = Skin.SLOT_SIZE + 2 * MARGIN
    local textWidth = width - textLeft - BUTTONS_ROOM - MARGIN
    local name = Controls.CreateText(row, "GameFontHighlight")
    name:SetPoint("BOTTOMLEFT", row, "LEFT", textLeft, 0)
    name:SetWidth(textWidth)
    name:SetJustifyH("LEFT")
    name:SetMaxLines(NAME_LINES)
    local detail = Controls.CreateText(row, "GameFontDisableSmall")
    detail:SetPoint("TOPLEFT", row, "LEFT", textLeft, -2)

    local function AddButton(textKey, run)
        return Controls.CreateButton(row, textKey, function()
            run(row.name)
        end)
    end
    local reset = AddButton("YES_reset", Dialogs.ResetProfile)
    reset:SetPoint("RIGHT", -MARGIN, 0)
    local delete = AddButton("YES_delete", Dialogs.DeleteProfile)
    delete:SetPoint("RIGHT", -MARGIN, 0)
    local copy = AddButton("YES_copy", Dialogs.CopyProfile)

    function row.Refresh()
        local isActive = row.name == Database.activeProfile
        local canDelete = tContains(Database:GetDeletableProfiles(), row.name)
        local shape = L[Options.PROFILE.shape.textPrefix .. row.profile.shape]
        mark:SetShown(isActive)
        row.picture.mark:SetShown(isActive)
        row.picture.Refresh()
        name:SetText(Dialogs.DescribeProfile(row.name))
        detail:SetText(
            isActive and L["PROFILE_IN_USE"]
                or L["PROFILE_LOOK"]:format(shape, Options.DescribePixels(row.profile.size))
        )
        for _, button in ipairs({ reset, delete, copy }) do
            button.Refresh()
        end
        reset:SetShown(isActive)
        delete:SetShown(canDelete)
        copy:SetShown(not isActive)
        copy:ClearAllPoints()
        if canDelete then
            copy:SetPoint("RIGHT", delete, "LEFT", -BUTTON_MARGIN, 0)
        else
            copy:SetPoint("RIGHT", -MARGIN, 0)
        end
    end
end

--- Creates the list, with the room that it is given.
function ProfileList.Create(parent, width, height)
    local list = CreateFrame("Frame", nil, parent)
    list:SetSize(width, height)
    local boxWidth = width - SCROLL_BAR_MARGIN - SCROLL_BAR_WIDTH
    local box = CreateFrame("Frame", nil, list, "WowScrollBoxList")
    box:SetPoint("TOPLEFT")
    box:SetSize(boxWidth, height)
    local bar = CreateFrame("EventFrame", nil, list, "MinimalScrollBar")
    bar:SetPoint("TOPLEFT", box, "TOPRIGHT", SCROLL_BAR_MARGIN, 0)
    bar:SetPoint("BOTTOMLEFT", box, "BOTTOMRIGHT", SCROLL_BAR_MARGIN, 0)
    bar:SetHideIfUnscrollable(true)

    local rows, spell = {}, nil -- the rows that the game made, and the icon that they have
    local view = CreateScrollBoxListLinearView(0, 0, 0, 0, ROW_MARGIN)
    view:SetElementExtent(ROW_HEIGHT)
    view:SetElementInitializer("Frame", function(row, item)
        row.name, row.profile = item.name, item.profile
        if not row.Refresh then
            CreateRow(row, boxWidth)
            rows[#rows + 1] = row
        end
        row.Refresh()
        row.picture.SetSpell(spell)
    end)
    ScrollUtil.InitScrollBoxListWithScrollBar(box, bar, view)

    function list.Refresh()
        local items = {}
        for i, name in ipairs(Database:GetProfileNames()) do
            items[i] = { name = name, profile = Database:GetProfile(name) }
        end
        box:SetDataProvider(CreateDataProvider(items), ScrollBoxConstants.RetainScrollPosition)
    end
    function list.SetSpell(texture)
        spell = texture
        for _, row in ipairs(rows) do
            row.picture.SetSpell(texture)
        end
    end
    return list
end
