---@type LazySpec
return {
  {
    "mfussenegger/nvim-jdtls",
    dependencies = {
      "mfussenegger/nvim-dap",
      "nvim-lua/plenary.nvim",
      {
        "JavaHello/spring-boot.nvim",
        opts = {
          project_filter = function(root_dir)
            return require("spring_boot.util").has_spring_boot_dependency(root_dir)
          end,
        },
      },
    },
    config = function()
      require "config.java.commands"
      require "config.java.keymaps"
    end,
  },
}
