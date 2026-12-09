---@type LazySpec
return {
  {
    "mfussenegger/nvim-jdtls",
    dependencies = {
      "mfussenegger/nvim-dap",
      "nvim-lua/plenary.nvim",
      "JavaHello/spring-boot.nvim",
    },
    config = function()
      require "config.java.commands"
      require "config.java.keymaps"
    end,
  },
}
