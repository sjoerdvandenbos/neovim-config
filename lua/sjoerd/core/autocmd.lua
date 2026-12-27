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

-- quietlight ships NormalFloat with the same bg as Normal, so floats are
-- invisible against the buffer, and Comment at ~1.6:1 contrast. Darken both.
vim.api.nvim_create_autocmd("ColorScheme", {
    group = group,
    pattern = "quietlight",
    callback = function()
        vim.api.nvim_set_hl(0, "NormalFloat", { fg = "#333333", bg = "#eaeaea" })
        vim.api.nvim_set_hl(0, "FloatBorder", { fg = "#8a8a8a", bg = "#eaeaea" })
        vim.api.nvim_set_hl(0, "Comment", { fg = "#7a7a7a", italic = true })
        vim.api.nvim_set_hl(0, "Pmenu", { fg = "#333333", bg = "#eaeaea" })

        -- Punctuation ships at ~2:1, so periods/commas/brackets vanish into
        -- the background in hover code blocks. Same hue, darker.
        for _, g in ipairs({
            "@punctuation.delimiter",
            "@punctuation.bracket",
            "@punctuation.special",
            "Delimiter",
        }) do
            vim.api.nvim_set_hl(0, g, { fg = "#5f6670" })
        end
        vim.api.nvim_set_hl(0, "@operator", { fg = "#5a5a5a" })
        vim.api.nvim_set_hl(0, "Operator", { fg = "#5a5a5a" })
        vim.api.nvim_set_hl(0, "Conceal", { fg = "#6f737a" })

        -- listchars ship at ~1:1 against the buffer, i.e. invisible.
        vim.api.nvim_set_hl(0, "NonText", { fg = "#8a8f9c", bold = true })
        vim.api.nvim_set_hl(0, "Whitespace", { fg = "#8a8f9c", bold = true })

        -- No fg/bg: the paren keeps its own syntax colors and the underlying
        -- block cursor stays the only inverted cell on screen.
        vim.api.nvim_set_hl(0, "MatchParen", { underline = true, sp = "#7a3e9d" })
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

