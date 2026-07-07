return {
  "lukas-reineke/indent-blankline.nvim",
  main = "ibl",
  event = { "BufReadPost", "BufNewFile" },
  config = function()
    local hooks = require("ibl.hooks")
    hooks.register(hooks.type.HIGHLIGHT_SETUP, function()
      vim.api.nvim_set_hl(0, "IblScope", { fg = "#89b4fa", bold = true })
    end)
    require("ibl").setup({
      indent = { char = "┊" },
      scope = { enabled = true, char = "┃", highlight = "IblScope", show_start = false, show_end = false },
    })
  end,
}
