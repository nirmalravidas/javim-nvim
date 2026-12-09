-- Theme selection
local theme = "github_dark_dimmed"

-- Available themes:
-- "catppuccin"
-- "nordic"
-- "sonokai"
-- "kanagawa"
-- "nightfox"
-- "github_dark"
-- "github_dark_dimmed"
-- "github_dark_default"
-- "github_dark_high_contrast"
-- "github_light"
-- "github_light_default"

return {
  -- Catppuccin
  {
    "catppuccin/nvim",
    name = "catppuccin",
    lazy = false,
    priority = 1000,
    opts = {
      flavour = "mocha",
      transparent_background = true,
    },
  },

  -- Nordic
  {
    "AlexvZyl/nordic.nvim",
    name = "nordic",
    lazy = false,
    priority = 1000,
  },

  -- Sonokai
  {
    "sainnhe/sonokai",
    name = "sonokai",
    lazy = false,
    priority = 1000,
    init = function()
      vim.g.sonokai_style = "atlantis"
      vim.g.sonokai_transparent_background = 0
    end,
  },

  -- Kanagawa
  {
    "rebelot/kanagawa.nvim",
    name = "kanagawa",
    lazy = false,
    priority = 1000,
    opts = {
      transparent = true,
      theme = "wave",
    },
  },

  -- Nightfox
  {
    "EdenEast/nightfox.nvim",
    name = "nightfox",
    lazy = false,
    priority = 1000,
  },

  -- GitHub Theme
  {
    "projekt0n/github-nvim-theme",
    name = "github-theme",
    lazy = false,
    priority = 1000,
    opts = {
      options = {
        transparent = false,
        sidebars = {
          enable = true,
          list = {},
        },
        floats = true,
      },
    },
  },

  -- Apply selected theme
  {
    "AstroNvim/astrotheme",
    optional = true,
  },

  {
    "AstroNvim/astroui",
    opts = {
      colorscheme = theme,
    },
  },
}
