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
    "RegisterForDrag",
    "RemoveMaskTexture",
    "SetAllPoints",
    "SetBlendMode",
    "SetClampedToScreen",
    "SetColorTexture",
    "SetDuration",
    "SetFromAlpha",
    "SetMovable",
    "SetOrder",
    "SetSize",
    "SetTexCoord",
    "SetToAlpha",
    "Stop",
}) do
    methods[name] = function() end
end

local function NewWidget()
    return setmetatable({ isShown = true, alpha = 1, scripts = {} }, metatable)
end

methods.CreateTexture = NewWidget
methods.CreateMaskTexture = NewWidget
methods.CreateAnimationGroup = NewWidget
methods.CreateAnimation = NewWidget

function methods.Play()
    interface.pulses = interface.pulses + 1
end

function methods.SetTexture(self, texture)
    self.texture = texture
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
    self.isShown = false
end

function methods.IsShown(self)
    return self.isShown
end

local createEventFrame = _G.CreateFrame

function _G.CreateFrame(_, name)
    local frame = createEventFrame()
    frame.isShown, frame.alpha = true, 1
    frames[#frames + 1] = setmetatable(frame, metatable)
    if name then
        _G[name] = frame
    end
    return frame
end

_G.UIParent = NewWidget()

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

return interface
