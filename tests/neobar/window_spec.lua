-- window.lua's render() calls each registered adapter's is_open(), so
-- these tests register STUB adapters rather than relying on the real
-- explorer/git/plugins ones — isolates the render/width/padding logic
-- (what this file actually owns) from whether Snacks/lazy.nvim happen
-- to be loaded in whatever environment runs the test suite.

local neobar = require("neobar")
local window = require("neobar.window")

describe("neobar.window render()", function()
    before_each(function()
        -- fresh buffer per test so line counts/content from a
        -- previous test can't leak into the next one
        window.buf = vim.api.nvim_create_buf(false, true)
        vim.bo[window.buf].filetype = "neobar"

        neobar.register({
            name = "explorer",
            open = function() end,
            is_open = function()
                return false
            end,
        })
        neobar.register({
            name = "git",
            open = function() end,
            is_open = function()
                return true
            end,
        })
        neobar.register({
            name = "plugins",
            open = function() end,
            is_open = function()
                return false
            end,
        })
    end)

    it("renders top pad + icon rows + gaps for each visible icon", function()
        window.render()
        local lines = vim.api.nvim_buf_get_lines(window.buf, 0, -1, false)
        -- 3 registered adapters -> 1 top pad + 3*(icon + gap) = 7 lines
        assert.are.equal(7, #lines)
    end)

    it("pads icon rows to 5 display cells (indicator + glyph + padding)", function()
        window.render()
        local lines = vim.api.nvim_buf_get_lines(window.buf, 0, -1, false)
        -- only non-blank lines (icon rows) must be width 5
        local icon_rows = 0
        for _, line in ipairs(lines) do
            if line ~= "" then
                icon_rows = icon_rows + 1
                assert.are.equal(5, vim.fn.strdisplaywidth(line))
            end
        end
        assert.are.equal(3, icon_rows)
    end)

    it("does not error when re-rendered repeatedly", function()
        -- render() is called again after every activation in real
        -- use (see activate_line()'s defer_fn) — this guards against
        -- anything that only works once (e.g. forgetting to clear the
        -- namespace before re-adding highlights)
        local ok = pcall(function()
            window.render()
            window.render()
            window.render()
        end)
        assert.is_true(ok)
    end)
end)

describe("neobar.window as a standalone split (no edgy)", function()
    local toggled

    before_each(function()
        neobar.setup({ edgy = false })
        toggled = 0
        neobar.register({
            name = "explorer",
            open = function()
                toggled = toggled + 1
            end,
            is_open = function()
                return false
            end,
        })
    end)

    after_each(function()
        window.close()
    end)

    it("takes its own column instead of covering the text", function()
        local editor = vim.api.nvim_get_current_win()
        window.open()
        assert.are.equal("", vim.api.nvim_win_get_config(window.win).relative)
        assert.are.equal(5, vim.api.nvim_win_get_width(window.win))
        assert.are.equal(0, vim.api.nvim_win_get_position(window.win)[2])
        assert.is_true(vim.api.nvim_win_get_position(editor)[2] > 5)
        vim.cmd("vsplit | wincmd =")
        assert.are.equal(5, vim.api.nvim_win_get_width(window.win))
        vim.cmd("close")
    end)

    it("focus() lands in the bar even when it had to open it", function()
        window.focus()
        assert.are.equal(window.win, vim.api.nvim_get_current_win())
    end)

    it("activates the icon that was clicked from another window, on the first click", function()
        -- Real input is only processed by an idle Neovim, so drive a child.
        local child = vim.fn.jobstart(
            { vim.v.progpath, "--embed", "--headless", "-u", "tests/minimal_init.lua" },
            { rpc = true }
        )
        local function lua(code)
            return vim.rpcrequest(child, "nvim_exec_lua", code, {})
        end
        lua([[
            vim.o.mouse = "a"
            _G.opened = 0
            local neobar = require("neobar")
            neobar.setup({ edgy = false })
            neobar.register({
                name = "explorer",
                open = function() _G.opened = _G.opened + 1 end,
                is_open = function() return false end,
            })
            _G.editor = vim.api.nvim_get_current_win()
            require("neobar.window").open()
            vim.cmd("redraw")
        ]])
        -- Row 0 is the top pad; explorer is the first icon, on row 1.
        vim.rpcrequest(child, "nvim_input_mouse", "left", "press", "", 0, 1, 2)
        vim.rpcrequest(child, "nvim_input_mouse", "left", "release", "", 0, 1, 2)
        vim.wait(1000, function()
            return lua("return _G.opened") > 0
        end)
        local opened = lua("return _G.opened")
        local back = lua("return vim.api.nvim_get_current_win() == _G.editor")
        vim.fn.jobstop(child)
        assert.are.equal(1, opened)
        assert.is_true(back)
    end)
end)
