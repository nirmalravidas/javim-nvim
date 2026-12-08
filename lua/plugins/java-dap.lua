---@type LazySpec
return {
  {
    "rcarriga/nvim-dap-ui",
    dependencies = {
      "mfussenegger/nvim-dap",
      "nvim-neotest/nvim-nio",
    },
    opts = {},
    config = function(_, opts)
      local dap = require "dap"
      local dapui = require "dapui"
      dapui.setup(opts)

      dap.listeners.after.event_initialized["java_dapui"] = function() dapui.open() end
      dap.listeners.before.event_terminated["java_dapui"] = function() dapui.close() end
      dap.listeners.before.event_exited["java_dapui"] = function() dapui.close() end
    end,
  },
}
