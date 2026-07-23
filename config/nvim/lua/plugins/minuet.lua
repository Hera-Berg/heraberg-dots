-- minuet-ai.nvim — AI code completion via your MacBook's 9B over Tailscale.
-- For lazy.nvim. Put in ~/.config/nvim/lua/plugins/minuet.lua (or inline).
--
-- The 9B is served by oMLX as an OpenAI-compatible endpoint. We use the
-- "openai_compatible" provider so we can point at an arbitrary baseURL + key.
-- Ghost-text (virtual text) mode = Copilot-style inline suggestions.
--
-- The API key is read from an env var so it isn't hardcoded here. Set it in
-- your shell profile on the travel laptop:
--   export OMLX_API_KEY="your-omlx-bearer-key"

return {
  "milanglacier/minuet-ai.nvim",
  dependencies = { "nvim-lua/plenary.nvim" },
  config = function()
    require("minuet").setup({
      provider = "openai_compatible",
      -- Keep requests light so completions stay fast on the shared queue.
      n_completions = 1,
      context_window = 4096,
      request_timeout = 4,        -- seconds; short so it never hangs the editor
      throttle = 1200,            -- ms between requests
      debounce = 500,             -- ms after you stop typing
      provider_options = {
        openai_compatible = {
          api_key = "OMLX_API_KEY",   -- name of the env var, not the key itself
          name = "oMLX-9B",
          end_point = "https://albook.tailb017fc.ts.net/omlx/v1/chat/completions",
          model = "9B",
          optional = {
            max_tokens = 128,        -- short completions = low latency
            top_p = 0.9,
            chat_template_kwargs = { enable_thinking = false },
          },
        },
      },
      virtualtext = {
        auto_trigger_ft = { "*" },   -- ghost-text in all filetypes
        keymap = {
          accept = "<Tab>",          -- Tab to accept the suggestion
          accept_line = "<C-a>",     -- accept one line
          prev = "<A-[>",
          next = "<A-]>",
          dismiss = "<A-e>",
        },
      },
    })
  end,
}
