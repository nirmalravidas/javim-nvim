---@type LazySpec
return {
  "nvim-neo-tree/neo-tree.nvim",
  opts = function(_, opts)
    opts.window = opts.window or {}
    opts.window.mappings = opts.window.mappings or {}
    opts.window.mappings["<space>"] = false

    opts.filesystem = opts.filesystem or {}
    opts.filesystem.window = opts.filesystem.window or {}
    opts.filesystem.window.mappings = opts.filesystem.window.mappings or {}
    opts.filesystem.window.mappings["<space>"] = false
    opts.filesystem.window.mappings["<space>jn"] = {
      function(state)
        local node = state.tree:get_node()
        if not node then
          vim.notify("Select a Java source folder or file first", vim.log.levels.WARN)
          return
        end
        local target_dir = node.type == "directory" and node.path or vim.fs.dirname(node.path)
        require("config.java.files").create_interactive(nil, target_dir)
      end,
      desc = "Java: create type in selected folder",
    }
  end,
}
