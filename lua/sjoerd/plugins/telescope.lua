return {
    'nvim-telescope/telescope.nvim',
    -- master, not 0.1.x: the 0.1.x previewer calls nvim-treesitter's legacy
    -- `parsers.ft_to_lang`, which the treesitter main branch dropped.
    dependencies = {
        'nvim-lua/plenary.nvim',
	'nvim-treesitter/nvim-treesitter',
    },
    config = function()
        local builtin = require('telescope.builtin')
	vim.keymap.set('n', '<leader>pf', builtin.find_files, {})
	vim.keymap.set('n', '<C-p>', builtin.git_files, {})
	vim.keymap.set('n', '<leader>ps', function()
		builtin.grep_string({ search = vim.fn.input("Grep > ") })
	end)
    end,
}

