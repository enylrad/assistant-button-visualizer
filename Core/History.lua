--[[----------------------------------------------------------------------------
    AssistantButtonVisualizer - History
    What the options were before each change, so that the player can go back. It
    is about the active profile, and is forgotten with the session.
------------------------------------------------------------------------------]]

local _, ns = ...

local Client = ns.Client

local History = {}
ns.History = History

local MOST_STEPS = 40
local HOLD_SECONDS = 0.6 -- a slider that is being dragged changes many times, and is one step

local steps = {} -- the oldest first, as { values, name, time }

--- Returns whether a change goes on with the last step: the same slider still moves, or several options change at once,
--- as with the button of the game for the defaults.
local function GoesOn(last, name, now)
    return now == last.time or (name ~= nil and name == last.name and now - last.time < HOLD_SECONDS)
end

--- Keeps what some options were before a change.
--- @param values table the value of each one that changes, by its name
--- @param name string|nil the option, if it is one that is dragged
function History:Add(values, name)
    local now = Client.GetTime()
    local last = steps[#steps]
    if not last or not GoesOn(last, name, now) then
        steps[#steps + 1] = { values = values, name = name, time = now }
        if #steps > MOST_STEPS then
            table.remove(steps, 1)
        end
        return
    end
    last.time = now
    for option, value in pairs(values) do
        if last.values[option] == nil then
            last.values[option] = value
        end
    end
end

--- Takes the last step out and returns its values, or nil if there is none.
function History:Take()
    local last = table.remove(steps)
    return last and last.values
end

function History:IsEmpty()
    return #steps == 0
end

function History:Clear()
    wipe(steps)
end
