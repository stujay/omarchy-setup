-- Options are automatically loaded before lazy.nvim startup.
require("config.remote_clipboard").setup()

vim.opt.relativenumber = false
vim.g.autoformat = false

-- Soft wrap at 80 characters
vim.opt.wrap = true        -- soft wrapping (visual, doesn't insert newlines)
vim.opt.linebreak = true   -- break at word boundaries, not mid-word
vim.opt.textwidth = 80     -- hard wrap when typing new text
vim.opt.colorcolumn = "80" -- visual marker at column 80
