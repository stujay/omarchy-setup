-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here

local map = vim.keymap.set

-- Escape insert mode with jj (30-year vim habit)
map("i", "jj", "<ESC>", { desc = "Escape insert mode" })

-- Date conversion under cursor (YYYY-MM-DD → "24 January 2026")
map("n", "<leader>d", function()
  require("stu.dates").convert_date_under_cursor()
end, { desc = "Convert date under cursor" })

-- File tree via Oil.nvim (buffer-based, no sidebar chrome — lean for 13")
map("n", "<leader>n", "<cmd>Oil --float<CR>", { desc = "File tree (Oil)" })

-- Yank file:line to clipboard
map("n", "<leader>yp", function()
  local path = vim.fn.expand("%:p")
  local line = vim.fn.line(".")
  local str = string.format("%s:%d", path, line)
  vim.fn.setreg("+", str)
  print("Yanked path:line → " .. str)
end, { desc = "Yank file:line to clipboard" })