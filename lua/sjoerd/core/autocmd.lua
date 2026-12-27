-- clear=true drops the previous registrations on every re-run, so :Reload
-- replaces these autocmds instead of stacking another copy of each.
local group = vim.api.nvim_create_augroup("sjoerd", { clear = true })

-- Sets the shell pwd to the path argument of nvim when launched from the terminal
vim.api.nvim_create_autocmd("VimEnter", {
    group = group,
    callback = function(event)
        local match = string.find(event.file, "oil://")
        if match then
            local dir = string.gsub(event.file, "oil://", "")
            vim.cmd(string.format("cd %s", dir))
        else
            vim.cmd("cd %:p:h")
        end
    end,
})

local two_space_ft = {
  "lua",
  "javascript",
  "typescript",
  "json",
  "yaml",
}
vim.api.nvim_create_autocmd("FileType", {
  group = group,
  pattern = two_space_ft,
  callback = function()
    vim.opt_local.tabstop = 2
    vim.opt_local.softtabstop = 2
    vim.opt_local.shiftwidth = 2
  end,
})

