--[[----------------------------------------------------------------------------
    AssistantButtonVisualizer - Window
    Shows the button large, as the options leave it, in the situation that the
    player wants to try. The options are in the page of the game.
------------------------------------------------------------------------------]]

local _, ns = ...

local Window = ns:NewModule("Window")
local Controls = ns.Controls

local FRAME_NAME = "AssistantButtonVisualizerWindow" -- the game asks for a global name to close it with Escape
local MARGIN, TITLE_HEIGHT, FOOTER_HEIGHT = 16, 22, 40
local WIDTH = ns.Preview.WIDTH + 2 * MARGIN
local HEIGHT = 490
local CLOSE_BUTTON_SIZE, CLOSE_BUTTON_RISE = 28, 3 -- as in the windows of the game
local BACKGROUND = "Interface\\FrameGeneral\\UI-Background-Rock" -- a tile, the one of the windows of the game
local BACKGROUND_LEFT, BACKGROUND_RIGHT, BACKGROUND_BOTTOM = 6, 2, 2 -- what the frame of the game leaves

--- Dresses the frame as the windows of the game, which can be dragged from anywhere that does nothing else.
local function CreateWindow()
    local frame = CreateFrame("Frame", FRAME_NAME, UIParent, "DefaultPanelBaseTemplate")
    frame:Hide()
    frame:SetSize(WIDTH, HEIGHT)
    frame:SetPoint("CENTER")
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
    tinsert(UISpecialFrames, FRAME_NAME)

    local background = frame:CreateTexture(nil, "BACKGROUND")
    background:SetTexture(BACKGROUND, "REPEAT", "REPEAT")
    background:SetHorizTile(true)
    background:SetVertTile(true)
    background:SetPoint("TOPLEFT", BACKGROUND_LEFT, -TITLE_HEIGHT)
    background:SetPoint("BOTTOMRIGHT", -BACKGROUND_RIGHT, BACKGROUND_BOTTOM)

    local close = CreateFrame("Button", nil, frame, "UIPanelCloseButtonNoScripts")
    close:SetSize(CLOSE_BUTTON_SIZE, CLOSE_BUTTON_SIZE)
    close:SetPoint("TOPRIGHT", 0, CLOSE_BUTTON_RISE)
    close:SetScript("OnClick", function()
        frame:Hide()
    end)
    return frame
end

function Window:Build()
    local frame = CreateWindow()
    self.frame = frame

    self.preview = ns.Preview.Create(frame)
    self.preview.frame:SetSize(ns.Preview.WIDTH, HEIGHT - TITLE_HEIGHT - FOOTER_HEIGHT)
    self.preview.frame:SetPoint("TOPLEFT", MARGIN, -(TITLE_HEIGHT + MARGIN))

    self.place = Controls.CreateButton(frame, "PLACE_ON_SCREEN", function()
        frame:Hide()
        ns.Mover:Start(false)
    end)
    self.place:SetPoint("BOTTOMRIGHT", -MARGIN, MARGIN / 2)
    self.allOptions = Controls.CreateButton(frame, "ALL_OPTIONS", function()
        ns.OptionsPage:Open()
    end)
    self.allOptions:SetPoint("BOTTOMLEFT", MARGIN, MARGIN / 2)
end

function Window:Refresh()
    if not self.frame or not self.frame:IsShown() then
        return
    end
    self.preview:Refresh()
    self.place.Refresh()
    self.allOptions.Refresh()
end

function Window:Open()
    if not self.frame then
        self:Build()
    end
    self.frame:Show()
    self.frame:Raise()
    self:Refresh()
end

function Window:OnLogin()
    local function Refresh()
        self:Refresh()
    end
    for _, message in ipairs({ "SETTINGS_CHANGED", "PROFILE_CHANGED", "LOCALE_CHANGED" }) do
        ns:RegisterMessage(ns.MESSAGES[message], Refresh)
    end
end
