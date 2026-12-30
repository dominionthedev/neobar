-- Minimal init for running neobar's test suite; use scripts/test.sh.
--
-- plenary.nvim and nui.nvim come from .deps/ if vendored there (as CI
-- does), otherwise from wherever lazy.nvim installed them. The live
-- adapter specs also want snacks.nvim and lazy.nvim, and report
-- themselves as pending without them.

vim.opt.swapfile = false
vim.opt.runtimepath:prepend(vim.fn.getcwd())

for _, name in ipairs({ "plenary.nvim", "nui.nvim", "snacks.nvim", "lazy.nvim" }) do
    for _, root in ipairs({ vim.fn.getcwd() .. "/.deps", vim.fn.stdpath("data") .. "/lazy" }) do
        if vim.fn.isdirectory(root .. "/" .. name) == 1 then
            vim.opt.runtimepath:append(root .. "/" .. name)
            break
        end
    end
end

vim.cmd("runtime plugin/plenary.vim")
