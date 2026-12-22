-- Autocmds are automatically loaded on the VeryLazy event
-- Default autocmds that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/autocmds.lua
--
-- Add any additional autocmds here
-- with `vim.api.nvim_create_autocmd`
--
-- Or remove existing autocmds by their group name (which is prefixed with `lazyvim_` for the defaults)
-- e.g. vim.api.nvim_del_augroup_by_name("lazyvim_wrap_spell")

-- CSV / TSV: no expandtab, tabstop=1 so commas align
vim.api.nvim_create_autocmd("FileType", {
  pattern = { "csv", "tsv" },
  callback = function()
    vim.opt_local.ts = 1
    vim.opt_local.sts = 1
    vim.opt_local.expandtab = false
  end,
})

-- Handlebars → HTML filetype
vim.api.nvim_create_autocmd({ "BufRead", "BufNewFile" }, {
  pattern = "*.hbs",
  command = "set filetype=html",
})

-- Fcitx5 IME integration — force Latin in Normal mode, restore IME in Insert
-- Essential for CJK polyglot workflow
local fcitx5state = tonumber(io.popen("fcitx5-remote"):read("*a")) or 1

vim.api.nvim_create_autocmd("InsertLeave", {
  pattern = "*",
  callback = function()
    fcitx5state = tonumber(io.popen("fcitx5-remote"):read("*a")) or 1
    os.execute("fcitx5-remote -c")
  end,
})

vim.api.nvim_create_autocmd("InsertEnter", {
  pattern = "*",
  callback = function()
    if fcitx5state == 2 then
      os.execute("fcitx5-remote -o")
    end
  end,
})

-- Allow :wqa / :qa to exit cleanly even with terminal buffers
vim.api.nvim_create_autocmd("QuitPre", {
  callback = function()
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
      if vim.bo[buf].buftype == "terminal" then
        pcall(vim.api.nvim_buf_delete, buf, { force = true })
      end
    end
  end,
})