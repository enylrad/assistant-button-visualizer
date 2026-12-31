--[[----------------------------------------------------------------------------
    AssistantButtonVisualizer - Window
    The two places where the button is changed with drawings: a window of its
    own, which the command opens at any time, and the page of the addon in the
    options of the game. Both have the same panel.
------------------------------------------------------------------------------]]

local _, ns = ...

local Window = ns:NewModule("Window")
local Controls = ns.Controls
local Panel = ns.Panel

local FRAME_NAME = "AssistantButtonVisualizerWindow" -- the game asks for a global name to close it with Escape
local MARGIN = Panel.MARGIN
local FOOTER_MARGIN = 8
local WIDTH = Panel.WIDTH + 2 * MARGIN
local HEIGHT = Controls.TITLE_HEIGHT + MARGIN + Panel.HEIGHT + FOOTER_MARGIN
local PAGE_TITLE_TOP, PAGE_PANEL_TOP = 16, 56

function Window:Build()
    local function Close()
        self.frame:Hide()
    end
    local frame = Controls.CreateWindow(WIDTH, HEIGHT, Close, FRAME_NAME)
    frame:SetPoint("CENTER")
    tinsert(UISpecialFrames, FRAME_NAME)
    self.frame = frame
    self.panel = Panel.Create(frame, Close)
    self.panel.frame:SetPoint("TOPLEFT", MARGIN, -(Controls.TITLE_HEIGHT + MARGIN))
    frame:SetClampRectInsets(0, self.panel:GetTabsWidth(), 0, 0) -- the tabs do not leave the screen either
end

function Window:Open()
    if not self.frame then
        self:Build()
    end
    self.frame:Show()
    self.frame:Raise()
    self:Refresh()
end

--------------------------------------------------------------------------------
-- The page of the options of the game
--------------------------------------------------------------------------------

--- Creates what the page holds.
--- @param leave function takes the options of the game away, to place the button on the screen
local function BuildPage(page, leave)
    local title = Controls.CreateText(page, "GameFontHighlightHuge")
    title:SetPoint("TOPLEFT", 0, -PAGE_TITLE_TOP)
    title:SetText(ns.title)
    page.panel = Panel.Create(page, leave)
end

--- Creates the frame that the game shows as a page, and what it holds when it is first seen. The game gives it its
--- place and its size, which is less than the one of the window, so the panel is made smaller to fit with its tabs.
function Window:CreatePage(leave)
    local page = CreateFrame("Frame")
    page:Hide()
    page:SetScript("OnShow", function()
        if not page.panel then
            BuildPage(page, leave)
        end
        local panel = page.panel
        local scale = math.min(1, page:GetWidth() / (Panel.WIDTH + MARGIN + panel:GetTabsWidth()))
        panel.frame:SetScale(scale)
        panel.frame:SetPoint("TOPLEFT", 0, -PAGE_PANEL_TOP / scale) -- measured in the scale of what moves
        panel:Refresh()
    end)
    self.page = page
    return page
end

--- Shows what changed, in the window and in the page.
function Window:Refresh()
    for _, place in ipairs({ self, self.page }) do
        if place.panel then
            place.panel:Refresh()
        end
    end
end

function Window:OnLogin()
    local function Refresh()
        self:Refresh()
    end
    for _, message in ipairs({ "SETTINGS_CHANGED", "PROFILE_CHANGED", "PROFILE_DELETED", "LOCALE_CHANGED" }) do
        ns:RegisterMessage(ns.MESSAGES[message], Refresh)
    end
    ns:RegisterEvent("PLAYER_SPECIALIZATION_CHANGED", Refresh) -- another one can have suggestions
end
