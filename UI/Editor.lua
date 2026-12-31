--[[----------------------------------------------------------------------------
    AssistantButtonVisualizer - Editor
    A small window beside the button while it is being placed, to give it its
    look right where it is going to be seen.

    - With /thisone move it opens at once, and Done finishes.
    - In the Edit Mode of the game it opens when the button is touched, and goes
      away when another frame is, as the windows of the game do. There is no
      Done, because the game is what finishes.
------------------------------------------------------------------------------]]

local _, ns = ...

local Editor = ns:NewModule("Editor")
local Button = ns.Button
local Controls = ns.Controls
local Database = ns.Database
local Mover = ns.Mover
local Options = ns.Options

local FORM_WIDTH = 336
local MARGIN, FOOTER_HEIGHT, BUTTON_MARGIN = 12, 40, 4
local TILES_MARGIN = 6
local TOP = Controls.TITLE_HEIGHT + MARGIN
local WIDTH = FORM_WIDTH + 2 * MARGIN
local DISTANCE = 120 -- from the center of the button: the largest one and its hint fit

--- Shows the button with the opacity that is being changed, which is not seen otherwise while it is moved.
local function ShowOpacity(name)
    return function()
        Button:SetSample(ns.settings[name])
    end
end

function Editor:CreateForm()
    local form = ns.Form.Create(self.frame, FORM_WIDTH, true)
    form:AddStyles()
    form:AddSpace(TILES_MARGIN)
    form:AddShapes()
    form:AddSpace(TILES_MARGIN)
    form:AddBorders()
    form:AddSpace(TILES_MARGIN)
    form:AddSlider("size", Options.DescribePixels)
    form:AddSlider("alphaCombat", Options.DescribePercent, ShowOpacity("alphaCombat"))
    form:AddSlider("alphaOutOfCombat", Options.DescribePercent, ShowOpacity("alphaOutOfCombat"))
    form:SetSpell(ns.Preview.SPELL)
    return form
end

--- Creates the buttons under the form, one beside another.
function Editor:CreateFooter()
    local function Add(textKey, run, isDead)
        local button = Controls.CreateButton(self.frame, textKey, run, isDead)
        local before = self.buttons[#self.buttons]
        if before then
            button:SetPoint("LEFT", before, "RIGHT", BUTTON_MARGIN, 0)
        else
            button:SetPoint("BOTTOMLEFT", MARGIN, MARGIN)
        end
        self.buttons[#self.buttons + 1] = button
        return button
    end
    self.buttons = {}
    Add("UNDO", function()
        Database:Undo()
    end, function()
        return not Database:CanUndo()
    end)
    Add("MORE_OPTIONS", function()
        self:Close()
        ns.Window:Open()
    end)
    Add("BUTTON_center", function()
        Database:ResetPosition()
    end, function()
        return Database:IsCentered()
    end)
    self.done = Add("DONE", function()
        self:Close()
    end)
end

function Editor:Build()
    self.frame = Controls.CreateWindow(WIDTH, 1, function()
        self:Close()
    end)
    self.notice = Controls.CreateNotice(self.frame, FORM_WIDTH)
    self.notice:SetPoint("TOPLEFT", MARGIN, -TOP)
    self.form = self:CreateForm()
    self:CreateFooter()
end

--- Puts the window at the right of the button, or at the left if it does not fit there. It is not tied to the button,
--- which changes its size: the slider would run away from the mouse.
function Editor:Place()
    local x, y = Button.frame:GetCenter()
    self.frame:ClearAllPoints()
    if x + DISTANCE + WIDTH <= UIParent:GetWidth() then
        self.frame:SetPoint("LEFT", UIParent, "BOTTOMLEFT", x + DISTANCE, y)
    else
        self.frame:SetPoint("RIGHT", UIParent, "BOTTOMLEFT", x - DISTANCE, y)
    end
end

--- Puts the form under the notice, or in its place when there is none.
function Editor:Arrange()
    local noticeHeight = self.notice.Refresh()
    local formTop = TOP + (noticeHeight > 0 and noticeHeight + TILES_MARGIN or 0)
    self.form.frame:SetPoint("TOPLEFT", MARGIN, -formTop)
    self.frame:SetHeight(formTop + self.form.height + FOOTER_HEIGHT)
end

function Editor:Refresh()
    if self.frame and self.frame:IsShown() then
        self:Arrange()
        self.form:Refresh()
        for _, button in ipairs(self.buttons) do
            button.Refresh()
        end
        self.done:SetShown(not Mover.fromEditMode)
    end
end

function Editor:Open()
    if not self.frame then
        self:Build()
    end
    self:Place()
    self.frame:Show()
    self:Refresh()
end

function Editor:Hide()
    if self.frame then
        self.frame:Hide()
    end
end

--- Goes away, and leaves the button where it is unless the game is still in its Edit Mode.
function Editor:Close()
    self:Hide()
    if not Mover.fromEditMode then
        Mover:Stop()
    end
end

function Editor:OnLogin()
    Button.frame:HookScript("OnDragStart", function()
        self:Hide() -- it would cover where the button goes
    end)
    Button.frame:HookScript("OnDragStop", function()
        if Mover.active then
            self:Open()
        end
    end)
    Button.frame:HookScript("OnMouseUp", function(_, mouseButton)
        if mouseButton == "LeftButton" and Mover.active then
            self:Open()
        end
    end)
    hooksecurefunc(EditModeManagerFrame, "SelectSystem", function()
        self:Hide()
    end)

    ns:RegisterMessage(ns.MESSAGES.MOVER_CHANGED, function(_, isMoving)
        if isMoving and not Mover.fromEditMode then
            self:Open()
        else
            self:Hide()
        end
    end)
    local function Refresh()
        self:Refresh()
    end
    ns:RegisterMessage(ns.MESSAGES.SETTINGS_CHANGED, Refresh)
    ns:RegisterMessage(ns.MESSAGES.LOCALE_CHANGED, Refresh)
    ns:RegisterEvent("PLAYER_SPECIALIZATION_CHANGED", Refresh) -- another one can have suggestions
    local function Follow()
        if self.frame and self.frame:IsShown() then
            self:Place()
            self:Refresh()
        end
    end
    ns:RegisterMessage(ns.MESSAGES.PROFILE_CHANGED, Follow)
    ns:RegisterMessage(ns.MESSAGES.POSITION_CHANGED, Follow)
end
