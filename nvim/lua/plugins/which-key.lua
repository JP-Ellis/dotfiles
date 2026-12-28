return {
  {
    "folke/which-key.nvim",
    opts = function()
      -- Neovim reports <c-c> to getcharstr() as an interrupt, which which-key
      -- takes as a cancel. That makes <c-c><c-c>, Neogit's submit, unreachable
      -- from the popup. Pass the key on when a mapping continues with it.
      local state = require("which-key.state")
      local getchar = state.getchar
      state.getchar = function()
        local ok, char = getchar()
        local node = state.state and state.state.node
        if not ok and char == "Keyboard interrupt" and node and node:find("<C-C>", { expand = true }) then
          return true, "\3"
        end
        return ok, char
      end
    end,
  },
}
