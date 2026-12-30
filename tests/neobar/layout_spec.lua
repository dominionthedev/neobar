local neobar = require("neobar")
local layout = require("neobar.layout")

--- An adapter with explicit open/close, like the dapui one.
local function tool(name, sides)
    local t = { name = name, sides = sides, opened = false }
    t.open = function()
        t.opened = true
    end
    t.close = function()
        t.opened = false
    end
    t.is_open = function()
        return t.opened
    end
    neobar.register(t)
    return t
end

describe("neobar.layout", function()
    local notify, messages

    before_each(function()
        neobar.setup({ edgy = false })
        layout.reset()
        messages = {}
        notify = vim.notify
        vim.notify = function(msg)
            table.insert(messages, msg)
        end
    end)

    after_each(function()
        vim.notify = notify
    end)

    it("closes an open tool when it is activated again", function()
        local t = tool("__toggle", { "right" })
        layout.open("__toggle")
        assert.is_true(t.opened)
        assert.are.equal("__toggle", layout.active("right"))
        layout.open("__toggle")
        assert.is_false(t.opened)
        assert.is_nil(layout.active("right"))
    end)

    it("replaces a tool that shares any side, and leaves others alone", function()
        local a = tool("__a", { "left", "bottom" })
        local b = tool("__b", { "top" })
        local c = tool("__c", { "bottom" })
        layout.open("__a")
        layout.open("__b")
        layout.open("__c")
        assert.is_false(a.opened)
        assert.is_true(b.opened)
        assert.is_true(c.opened)
        assert.is_nil(layout.active("left"))
    end)

    it("reports a tool that fails to open, and doesn't call it active", function()
        neobar.register({
            name = "__boom",
            side = "right",
            open = function()
                error("kaput")
            end,
            is_open = function()
                return false
            end,
        })
        layout.open("__boom")
        assert.are.equal(1, #messages)
        assert.is_truthy(messages[1]:find("__boom", 1, true))
        assert.is_truthy(messages[1]:find("kaput", 1, true))
        assert.is_nil(layout.active("right"))
    end)

    it("lets a slot's side override a built-in's default sides", function()
        neobar.setup({ edgy = false, slots = { debug = { side = "right" } } })
        assert.are.same({ "right" }, layout.sides_for("debug"))
        neobar.setup({ edgy = false })
        assert.are.same({ "left", "bottom" }, layout.sides_for("debug"))
    end)

    it("notifies instead of erroring when a tool's plugin is missing", function()
        local snacks = _G.Snacks
        _G.Snacks = nil
        layout.open("explorer")
        _G.Snacks = snacks
        assert.are.same({ "neobar: Snacks.explorer is not available" }, messages)
    end)
end)
