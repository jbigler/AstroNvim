-- Default sort starts with "local", which lists buffer-local maps (e.g. gitsigns' <Leader>g*) before global ones.
---@type LazySpec
return {
  "folke/which-key.nvim",
  opts = {
    sort = { "order", "group", "alphanum", "mod" },
  },
}
