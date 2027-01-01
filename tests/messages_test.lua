local suite = ...
local test, equal = suite.test, suite.equal

test("a message reaches everybody who asked for it, in order, with what goes along", function()
    local ns = suite.load()
    local heard = {}
    for _, listener in ipairs({ "first", "second" }) do
        ns:RegisterMessage(ns.MESSAGES.MOVER_CHANGED, function(_, isMoving)
            heard[#heard + 1] = { listener, isMoving }
        end)
    end
    ns:SendMessage(ns.MESSAGES.POSITION_CHANGED)
    ns:SendMessage(ns.MESSAGES.MOVER_CHANGED, true)
    equal(heard, { { "first", true }, { "second", true } })
end)

test("a message that is not in the list is an error, and not a silence", function()
    local ns = suite.load()
    local ok, problem = pcall(function()
        return ns.MESSAGES.MOVER_CHANGE
    end)
    equal(ok, false)
    equal(problem:find("MOVER_CHANGE", 1, true) ~= nil, true)
end)
