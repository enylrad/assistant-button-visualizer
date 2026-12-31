--[[----------------------------------------------------------------------------
    AssistantButtonVisualizer - Form
    Options one under another, drawn with the pieces of Controls. Each tab of the
    window is one, and so is the small one beside the button. What the look of the
    button has is said here, and the rest by who makes the form.
------------------------------------------------------------------------------]]

local _, ns = ...

local Controls = ns.Controls
local Database = ns.Database
local Options = ns.Options
local Styles = ns.Styles
local L = ns.L

local HEADING_HEIGHT, GROUP_MARGIN, LINE_MARGIN = 20, 10, 6
local TILE_ICON_SIZE = 40
local COMPACT_ICON_SIZE = 26
local STYLE_ICON_SIZES = { DISCREET = 28, CLASSIC = 40, LARGE = 50 } -- they say which one is larger

local Form = {}
Form.__index = Form
ns.Form = Form

--- Creates an empty one. Its frame grows as things are added.
--- @param isCompact boolean|nil whether the choices are small, with the name of each one under the mouse
function Form.Create(parent, width, isCompact)
    local self = setmetatable({ width = width, height = 0, isCompact = isCompact, controls = {} }, Form)
    self.iconSize = isCompact and COMPACT_ICON_SIZE or TILE_ICON_SIZE
    self.frame = CreateFrame("Frame", nil, parent)
    self.frame:SetSize(width, 1)
    return self
end

function Form:AddSpace(height)
    self.height = self.height + height
    self.frame:SetHeight(self.height)
end

--- Puts something under what the form has, and refreshes it from now on.
function Form:Add(control, height)
    control:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 0, -self.height)
    self:AddSpace(height or control:GetHeight())
    self.controls[#self.controls + 1] = control
end

--- Adds a line of text. `getText` is asked for it each time.
function Form:AddText(font, height, getText)
    local text = Controls.CreateText(self.frame, font)
    function text.Refresh()
        text:SetText(getText())
    end
    self:Add(text, height)
end

function Form:AddHeading(textKey)
    self:AddSpace(self.height > 0 and GROUP_MARGIN or 0)
    self:AddText("GameFontNormal", HEADING_HEIGHT, function()
        return L[textKey]
    end)
end

--- Adds a drawn choice for each value of an option.
--- @param getPicture function(value) gives the picture of that value, as Controls takes it
--- @param isDead function(value)|nil whether it cannot be chosen now
function Form:AddTiles(option, getChosen, choose, getPicture, isDead)
    local choices = {}
    for i, value in ipairs(option.choices) do
        choices[i] = {
            text = option.textPrefix .. value,
            choose = function()
                choose(value)
                ns.OptionsPage:Refresh()
            end,
            isChosen = function()
                return getChosen() == value
            end,
            isDead = isDead and function()
                return isDead(value)
            end,
            picture = getPicture(value),
        }
    end
    self:Add(Controls.CreateTiles(self.frame, self.width, choices, self.isCompact))
end

--- Returns what to do after the player changes something.
local function Then(onChange)
    return function()
        if onChange then
            onChange()
        end
        ns.OptionsPage:Refresh()
    end
end

--- Adds an option that is yes or no.
--- @param onChange function|nil what else to do when the player changes it
function Form:AddCheck(name, picture, onChange)
    self:Add(Controls.CreateCheck(self.frame, self.width, name, picture, Then(onChange)))
    self:AddSpace(LINE_MARGIN)
end

--- Adds an option that is a number.
--- @param onChange function|nil what else to do when the player changes it
function Form:AddSlider(name, describe, onChange)
    self:Add(Controls.CreateSlider(self.frame, self.width, name, describe, Then(onChange)))
end

--- Puts the icon of a spell in every picture of the button.
function Form:SetSpell(texture)
    for _, control in ipairs(self.controls) do
        if control.SetSpell then
            control.SetSpell(texture)
        end
    end
end

function Form:Refresh()
    for _, control in ipairs(self.controls) do
        control.Refresh()
    end
end

--------------------------------------------------------------------------------
-- The look of the button
--------------------------------------------------------------------------------

--- Returns the options of the active profile, with some of them changed.
local function With(changes)
    return setmetatable(changes, { __index = ns.settings })
end

--- Returns whether the shape of now can have that border.
local function CanHaveBorder(border)
    return Options.GetBorder(With({ border = border })) == border
end

local function IsBorderDead(border)
    return not Options.HasEffect("border", ns.settings) or not CanHaveBorder(border)
end

--- Returns a picture of the button.
--- @param getChanges function|nil gives the options that are others in it, which can depend on the ones of now
function Form:Draw(getChanges)
    return {
        draw = function(look)
            look:Apply(With(getChanges and getChanges() or {}), self.iconSize)
        end,
    }
end

--- @param onChoose function|nil what else to do when the player chooses one
function Form:AddStyles(onChoose)
    self:AddTiles({ choices = Styles.ORDER, textPrefix = "STYLE_" }, function()
        return Styles.Find(ns.settings)
    end, function(style)
        if onChoose then
            onChoose()
        end
        Styles.Apply(style)
    end, function(style)
        if self.isCompact then
            return nil -- so small, all of them would look alike
        end
        return {
            draw = function(look)
                look:Apply(Styles.LOOKS[style], STYLE_ICON_SIZES[style])
            end,
        }
    end)
end

function Form:AddShapes()
    self:AddTiles(Options.PROFILE.shape, function()
        return ns.settings.shape
    end, function(shape)
        Database:Set("shape", shape)
    end, function(shape)
        return self:Draw(function()
            return { shape = shape }
        end)
    end)
end

--- The borders that a shape cannot have are drawn over the square, which has them all.
function Form:AddBorders()
    self:AddTiles(Options.PROFILE.border, function()
        return Options.GetBorder(ns.settings)
    end, function(border)
        Database:Set("border", border)
    end, function(border)
        return self:Draw(function()
            return { border = border, shape = not CanHaveBorder(border) and "square" or nil }
        end)
    end, IsBorderDead)
end
