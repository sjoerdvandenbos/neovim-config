-- No computed indent for Scala: neither indent/scala.vim nor nvim-treesitter's
-- query handles Scala 3 braceless syntax (wrong indent after for-generators,
-- `=>`, `if … then`, `match`, method chains). A new line copies the previous
-- line's indent; adjust with <C-t> / <C-d> in insert mode (shiftwidth is 2,
-- from ftplugin/scala.vim). Lives in after/ so it overrides indent/scala.vim;
-- treesitter.lua skips its indentexpr for Scala for the same reason.
vim.bo.indentexpr = ''
vim.bo.smartindent = false -- the global one would still indent after `{`, `for`, `if`, ...
vim.bo.autoindent = true

vim.b.undo_indent = (vim.b.undo_indent and vim.b.undo_indent .. ' | ' or '')
  .. 'setlocal indentexpr< smartindent< autoindent<'

-- The global visual J/K (core/remap.lua) end in `=`, which falls back to C
-- indenting when indentexpr is empty. Move lines without re-indenting instead.
vim.keymap.set("x", "J", ":m '>+1<CR>gv", { buffer = true })
vim.keymap.set("x", "K", ":m '<-2<CR>gv", { buffer = true })
