--[[----------------------------------------------------------------------------
    The interface of the game, made up: widgets that draw nothing, and keep what
    a player would see. A test gets it with suite.useInterface().

    A method that is not here is an error, as in the game. When the button starts
    using another one, it is added after reading in the source of the client that
    it exists. How anything looks is only seen in the game.
------------------------------------------------------------------------------]]

local game = ...

local interface = { pulses = 0 } -- how many times the button flashed

local methods = {}
local metatable = { __index = methods }
local frames = {}

-- What only changes how something looks, and no test asks about.
for _, name in ipairs({
    "AddMaskTexture",
    "Pause",
    "RegisterForDrag",
    "Raise",
    "RemoveMaskTexture",
    "SetAllPoints",
    "SetAtlas",
    "SetBlendMode",
    "SetClampedToScreen",
    "SetClampRectInsets",
    "SetClipsChildren",
    "SetColorTexture",
    "SetDrawBling",
    "SetDrawEdge",
    "SetDuration",
    "SetFrameLevel",
    "SetFontObject",
    "SetFrameStrata",
    "SetFromAlpha",
    "SetHeight",
    "SetHideCountdownNumbers",
    "SetHideIfUnscrollable",
    "SetHorizTile",
    "SetJustifyH",
    "SetMaxLines",
    "SetMotionScriptsWhileDisabled",
    "SetMovable",
    "SetOrder",
    "SetScale",
    "SetSize",
    "SetSwipeTexture",
    "SetTexCoord",
    "SetToAlpha",
    "SetToplevel",
    "SetVertTile",
    "SetWidth",
    "Stop",
}) do
    methods[name] = function() end
end

local function NewWidget()
    return setmetatable({ isShown = true, alpha = 1, scripts = {} }, metatable)
end

methods.CreateTexture = NewWidget

local writings = {} -- every text that a frame can show

function methods.CreateFontString(self)
    local writing = NewWidget()
    writing.parent = self
    writings[#writings + 1] = writing
    return writing
end

methods.CreateMaskTexture = NewWidget
methods.CreateAnimationGroup = NewWidget
methods.CreateAnimation = NewWidget

function methods.GetFrameLevel()
    return 1
end

function methods.GetName(self)
    return self.name
end

function methods.HookScript(self, script, handler)
    local before = self.scripts[script]
    self.scripts[script] = function(...)
        if before then
            before(...)
        end
        handler(...)
    end
end

function methods.SetText(self, text)
    self.text = text
end

function methods.Play()
    interface.pulses = interface.pulses + 1
end

function methods.SetTexture(self, texture)
    self.texture = texture
end

--- What a cooldown draws: the object of the game, or its seconds.
function methods.SetCooldownFromDurationObject(self, duration)
    self.sweep = duration
end

function methods.SetCooldown(self, _, seconds)
    self.sweep = seconds
end

function methods.Clear(self)
    self.sweep = nil
end

function methods.SetDesaturated(self, isDesaturated)
    self.isDesaturated = isDesaturated
end

function methods.SetVertexColor(self, red, green, blue)
    self.color = { red, green, blue }
end

function methods.SetAlpha(self, alpha)
    self.alpha = alpha
end

function methods.GetAlpha(self)
    return self.alpha
end

function methods.EnableMouse(self, isEnabled)
    self.hasMouse = isEnabled
end

function methods.StartMoving(self)
    self.isPicked = true
end

function methods.StopMovingOrSizing(self)
    self.isPicked = false
end

function methods.SetPoint(self, ...)
    self.place = { ... }
end

function methods.ClearAllPoints(self)
    self.place = nil
end

function methods.GetPoint(self)
    return unpack(self.place, 1, 5)
end

function methods.SetShown(self, isShown)
    assert(type(isShown) == "boolean", "SetShown takes true or false")
    self.isShown = isShown
end

function methods.Show(self)
    self.isShown = true
end

function methods.Hide(self)
    local wasShown = self.isShown
    self.isShown = false
    if wasShown and self.scripts.OnHide then
        self.scripts.OnHide(self)
    end
end

function methods.IsShown(self)
    return self.isShown
end

function methods.IsVisible(self)
    while self do
        if not self.isShown then
            return false
        end
        self = self.parent
    end
    return true
end

function methods.SetEnabled(self, isEnabled)
    self.isDimmed = not isEnabled
end

function methods.GetHeight()
    return 1
end

--- Where a frame is comes from who made it: nothing is laid out here.
function methods.GetCenter(self)
    return unpack(self.center or { 960, 540 })
end

function methods.GetWidth()
    return 1
end

function methods.GetStringHeight()
    return 12
end

function methods.GetStringWidth()
    return 1
end

function methods.GetTextWidth()
    return 1
end

-- What the templates of the game give a frame, read in Blizzard_SharedXML.
local templates = {
    DefaultPanelBaseTemplate = function(frame)
        frame.TitleContainer = { TitleText = NewWidget() }
    end,
    LargeSideTabButtonTemplate = function(frame)
        frame.Icon = NewWidget()
        function frame.SetFillToInterior() end
        function frame.SetChecked(_, isChecked)
            frame.isChecked = isChecked
        end
        function frame.SetCustomOnMouseUpHandler(_, run)
            frame.onMouseUp = run
        end
    end,
    MinimalSliderWithSteppersTemplate = function(frame)
        function frame.Init(_, value, _, _, _, describe)
            frame.value, frame.describe = value, describe[_G.MinimalSliderWithSteppersMixin.Label.Right]
        end
        function frame.RegisterCallback(_, _, run)
            frame.onChange = run
        end
        function frame.SetValue(_, value)
            if value ~= frame.value then
                frame.value = value
                frame.onChange(frame, value)
            end
        end
        function frame.FormatValue(_, value)
            frame.text = frame.describe(value)
        end
    end,
}

-- The list of the game, read in Blizzard_Menu. It is made each time it is opened, and its text is the one it is given.
function templates.WowStyle1DropdownTemplate(frame)
    function frame.SetupMenu(_, generate)
        function frame.open()
            local choices = {}
            generate(frame, {
                CreateRadio = function(_, text, isChosen, choose, value)
                    choices[#choices + 1] = { text = text, isChosen = isChosen, choose = choose, value = value }
                end,
            })
            return choices
        end
    end
    function frame.OverrideText(_, text)
        frame.text = text
    end
end

local createEventFrame = _G.CreateFrame

function _G.CreateFrame(kind, name, parent, template)
    local frame = createEventFrame()
    frame.kind = kind
    frame.isShown, frame.alpha, frame.parent = true, 1, parent
    if templates[template] then
        templates[template](frame)
    end
    frames[#frames + 1] = setmetatable(frame, metatable)
    if name then
        frame.name = name
        _G[name] = frame
    end
    return frame
end

_G.UIParent = NewWidget()
function _G.UIParent.GetWidth()
    return 1920
end

_G.UISpecialFrames = {}
_G.tinsert = table.insert

local gameCallbacks = {} -- what the game tells through EventRegistry, such as entering Edit Mode

_G.EventRegistry = {
    RegisterCallback = function(_, name, run)
        gameCallbacks[name] = run
    end,
}

_G.GameTooltip = NewWidget()
function _G.GameTooltip.SetOwner() end

_G.EditModeManagerFrame = { SelectSystem = function() end }

function _G.hooksecurefunc(object, name, run)
    local original = object[name]
    object[name] = function(...)
        original(...)
        run(...)
    end
end

--- Enters or leaves the Edit Mode of the game.
function interface.setEditMode(isEditing)
    gameCallbacks[isEditing and "EditMode.Enter" or "EditMode.Exit"]()
end

--- Presses Escape, which hides the special frames.
function interface.pressEscape()
    for _, name in ipairs(_G.UISpecialFrames) do
        _G[name]:Hide()
    end
end

--- Lists the places where the player reads that.
local function FindTexts(text)
    local found = {}
    for _, writing in ipairs(writings) do
        if writing.text == text and methods.IsVisible(writing) then
            found[#found + 1] = writing
        end
    end
    return found
end

--- Whether the player reads that somewhere in the window of the addon.
function interface.reads(text)
    return #FindTexts(text) > 0
end

--- In how many places the player reads it.
function interface.count(text)
    return #FindTexts(text)
end

--- Returns the button with that text, its own or one written over it.
local function FindButton(text)
    for _, writing in ipairs(FindTexts(text)) do
        if writing.parent.scripts.OnClick then
            return writing.parent
        end
    end
    for _, frame in ipairs(frames) do
        if frame.text == text and methods.IsVisible(frame) then
            return frame
        end
    end
    error("there is no button called " .. text)
end

--- Whether a button of the window can be clicked now.
function interface.canPress(text)
    return not FindButton(text).isDimmed
end

--- Clicks a button of the window.
function interface.press(text)
    assert(interface.canPress(text), text .. " is dimmed")
    FindButton(text).scripts.OnClick()
end

--- Returns the button that says that under the mouse.
local function FindPicture(name)
    for _, frame in ipairs(frames) do
        if frame.scripts.OnEnter and methods.IsVisible(frame) then
            frame.scripts.OnEnter(frame)
            if _G.GameTooltip.text == name then
                return frame
            end
        end
    end
    error("there is no picture called " .. name)
end

--- Clicks a picture that only says its name under the mouse. Returns false if it is dimmed.
function interface.pressPicture(name)
    local picture = FindPicture(name)
    if picture.isDimmed then
        return false
    end
    picture.scripts.OnClick()
    return true
end

--- Clicks a button of the line that says something, such as the one of a profile.
function interface.pressIn(line, text)
    for _, writing in ipairs(FindTexts(line)) do
        for _, frame in ipairs(frames) do
            if frame.parent == writing.parent and frame.text == text and methods.IsVisible(frame) then
                return frame.scripts.OnClick()
            end
        end
    end
    error("there is no button called " .. text .. " in " .. line)
end

--- Whether the mark of an option of the window is seen, or the light of the one that is chosen.
function interface.isMarked(text)
    return FindButton(text).mark.isShown
end

--- Chooses something in the list of the window that says that now.
function interface.chooseIn(text, wanted)
    for _, choice in ipairs(FindButton(text).open()) do
        if choice.text == wanted then
            return choice.choose(choice.value)
        end
    end
    error("there is no " .. wanted .. " in " .. text)
end

--- Lists what can be chosen there, with what is chosen now in brackets.
function interface.readList(text)
    local texts = {}
    for i, choice in ipairs(FindButton(text).open()) do
        texts[i] = choice.isChosen(choice.value) and "[" .. choice.text .. "]" or choice.text
    end
    return texts
end

--- Opens the tab of the window that has that name under the mouse.
function interface.openTab(name)
    for _, frame in ipairs(frames) do
        if frame.tooltipText == name and frame.onMouseUp then
            return frame:onMouseUp("LeftButton", true)
        end
    end
    error("there is no tab called " .. name)
end

--- Takes the slider beside a text to a number.
function interface.slide(text, value)
    for _, writing in ipairs(FindTexts(text)) do
        for _, frame in ipairs(frames) do
            if frame.parent == writing.parent and frame.onChange then
                return frame:SetValue(value)
            end
        end
    end
    error("there is no slider called " .. text)
end

-- Lists. All their rows are made at once, where the game only makes the ones that are seen.
_G.ScrollBoxConstants = { RetainScrollPosition = true }
_G.ScrollUtil = {}

function _G.CreateDataProvider(items)
    return items
end

function _G.CreateScrollBoxListLinearView()
    local view = {}
    function view.SetElementExtent() end
    function view.SetElementInitializer(_, kind, initialize)
        view.kind, view.initialize = kind, initialize
    end
    return view
end

function _G.ScrollUtil.InitScrollBoxListWithScrollBar(box, _, view)
    local rows = {}
    function box.SetDataProvider(_, items)
        for i = 1, math.max(#rows, #items) do
            rows[i] = rows[i] or _G.CreateFrame(view.kind, nil, box)
            rows[i]:SetShown(items[i] ~= nil)
            if items[i] then
                view.initialize(rows[i], items[i])
            end
        end
    end
end

--- Fades take no time here.
function _G.UIFrameFade(frame, fade)
    frame:SetAlpha(fade.endAlpha)
    if fade.finishedFunc then
        fade.finishedFunc()
    end
end

function _G.UIFrameFadeRemoveFrame() end

--- Lets so many seconds pass. Only what is shown hears it, as in the game.
function interface.wait(seconds)
    game.time = game.time + seconds
    for _, frame in ipairs(frames) do
        if frame.isShown and frame.scripts.OnUpdate then
            frame.scripts.OnUpdate(frame, seconds)
        end
    end
end

--- Takes the button to another place with the mouse, without leaving it there yet.
function interface.pick(...)
    local button = _G.AssistantButtonVisualizerFrame
    assert(button.hasMouse, "the game does not let a frame without the mouse be dragged")
    button.scripts.OnDragStart(button)
    button.place = { ... }
end

--- Clicks the button where it is, without moving it.
function interface.touch()
    local button = _G.AssistantButtonVisualizerFrame
    assert(button.hasMouse, "the click goes through it")
    button.scripts.OnMouseUp(button, "LeftButton")
end

--- Leaves the button in another place, as a player who drags it.
function interface.drag(...)
    interface.pick(...)
    local button = _G.AssistantButtonVisualizerFrame
    button.scripts.OnDragStop(button)
end

--- Whether the button goes with the mouse.
function interface.isPicked()
    return _G.AssistantButtonVisualizerFrame.isPicked == true
end

--- Whether the button hears the mouse. If not, clicks go through it.
function interface.hasMouse()
    return _G.AssistantButtonVisualizerFrame.hasMouse
end

--- What the player sees of the button, or nil if it is hidden.
--- Returns what the cooldown over a frame draws, or nil: see SetCooldownFromDurationObject.
function interface.getSweep(parent)
    for _, frame in ipairs(frames) do
        if frame.kind == "Cooldown" and frame.parent == parent then
            return frame.sweep
        end
    end
    error("there is no cooldown over it")
end

function interface.button()
    local button = _G.AssistantButtonVisualizerFrame
    if not button.isShown then
        return nil
    end
    return {
        texture = button.icon.texture,
        color = button.icon.color,
        isGray = button.icon.isDesaturated,
        alpha = button.alpha,
    }
end

--- Enters or leaves combat.
function interface.setCombat(isInCombat)
    game.isInCombat = isInCombat
    game.fire(isInCombat and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
end

--------------------------------------------------------------------------------
-- The options of the game, written after Blizzard_Settings_Shared
--------------------------------------------------------------------------------

_G.MinimalSliderWithSteppersMixin = { Label = { Right = 2 }, Event = { OnValueChanged = "OnValueChanged" } }

local drawnPage -- the frame of the addon that the game shows as a page

_G.Settings = {
    RegisterCanvasLayoutCategory = function(frame, name)
        drawnPage = { frame = frame, name = name }
        return {
            GetID = function()
                return name
            end,
        }
    end,
    RegisterAddOnCategory = function(category)
        drawnPage.isListed = category ~= nil
    end,
    OpenToCategory = function(name)
        assert(not game.isInCombat, "an addon cannot open that now")
        assert(drawnPage.isListed and name == drawnPage.name, "there is no page called " .. name)
        interface.openPage = name
        drawnPage.frame:Show()
        drawnPage.frame.scripts.OnShow(drawnPage.frame)
    end,
}

_G.SettingsPanel = {}

function _G.HideUIPanel(panel)
    assert(panel == _G.SettingsPanel and not game.isInCombat, "an addon cannot close that now")
    interface.openPage = nil
    drawnPage.frame:Hide()
end

local windows, shownWindow = {}, nil -- the small ones of the game, which ask something

function _G.StaticPopup_AddDefinition(name, definition)
    windows[name] = definition
end

function _G.StaticPopup_Show(name, about)
    shownWindow = assert(windows[name], "there is no window called " .. name)
    shownWindow.shownText = shownWindow.text:format(about)
end

function _G.StaticPopup_Hide(name)
    if shownWindow == windows[name] then
        shownWindow = nil
    end
end

--- What the small window of the game says, or nil when there is none.
function interface.readWindow()
    return shownWindow and shownWindow.shownText
end

--- Clicks a button of that window, which goes away.
function interface.answer(text)
    local window = assert(shownWindow, "there is no window")
    if text == window.button1 then
        window.OnAccept()
    else
        assert(text == window.button2, "there is no button called " .. text)
    end
    shownWindow = nil
end

return interface
