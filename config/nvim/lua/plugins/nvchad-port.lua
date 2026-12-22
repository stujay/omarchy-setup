-- Ported from NvChad (Parrot) — only what earns its keep on a 13" screen.
-- Everything else is either built into LazyVim or not worth the startup cost.

return {
  -- Vimwiki — only loads when you hit one of the keys
  {
    "vimwiki/vimwiki",
    keys = {
      { "<leader>ww", "<cmd>VimwikiDiaryIndex<CR>", desc = "Vimwiki diary (today)" },
      { "<leader>wi", "<cmd>VimwikiIndex<CR>", desc = "Vimwiki index" },
    },
    init = function()
      vim.g.vimwiki_list = {
        {
          path = "~/vimwiki",
          syntax = "markdown",
          ext = ".md",
          diary_relatives = 1,
        },
      }
    end,
  },

  -- Emmet — only on HTML-like filetypes
  { "mattn/emmet-vim", ft = { "html", "xml", "jsx", "vue", "svelte" }, lazy = false },
}