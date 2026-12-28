local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  local lazyrepo = "https://github.com/folke/lazy.nvim.git"
  local out = vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable", lazyrepo, lazypath })
  if vim.v.shell_error ~= 0 then
    vim.api.nvim_echo({
      { "Failed to clone lazy.nvim:\n", "ErrorMsg" },
      { out, "WarningMsg" },
      { "\nPress any key to exit..." },
    }, true, {})
    vim.fn.getchar()
    os.exit(1)
  end
end
vim.opt.rtp:prepend(lazypath)

vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

require("lazy").setup(
  {
    -- Theme
    { "emanuel2718/vanta.nvim", priority = 1000,
      config = function()
        require("config.vanta")
        require("config.theme").setup({ dark = "vanta", light = "lauds" })
      end },
    { "ntk148v/lauds", lazy = false, priority = 1000 },
    -- Visual
    {"rachartier/tiny-glimmer.nvim", event = "VeryLazy", priority = 10, opts= {} },
    { "b0o/incline.nvim", event = "VeryLazy", opts = {} },
    { "tadaa/vimade", opts = { fadelevel = 0.8} },
    { "folke/twilight.nvim", opts = { dimming = { color = {}, alpha = 0.8 } } },
    { "saghen/filler-begone.nvim" },
    -- Key
    { "folke/which-key.nvim", event = "VeryLazy",
      dependencies = { "nvim-mini/mini.icons", opts = {} },
      config = function()
        require("config.which_key")
        require("config.keys.which_key")
      end },

    -- Treesitter
    { "nvim-treesitter/nvim-treesitter", branch = "main", lazy = false, build = ":TSUpdate",
      dependencies = { "Hdoc1509/gh-actions.nvim" },
      config = function()
        require("gh-actions.tree-sitter").setup()
        require("config.treesitter")
      end  },
    { "nvim-treesitter/nvim-treesitter-context",
      dependencies = { "nvim-treesitter/nvim-treesitter" } },
    { "ckolkey/ts-node-action", opts = {} },
    -- LSP
    { "folke/lazydev.nvim", ft = "lua",
      dependencies = { { "DrKJeff16/wezterm-types", lazy = true } },
      config = function()
        require("config.lazydev")
      end },
    { "neovim/nvim-lspconfig" },
    { "mason-org/mason.nvim",
      config = function()
        require("config.mason")
      end },
    { "mason-org/mason-lspconfig.nvim", opts = { ensure_installed = {} } },
    { "junnplus/lsp-setup.nvim", lazy = true,
      config = function()
        require("config.lsp_setup")
      end },
    -- Linter
    { "mfussenegger/nvim-lint",
      config = function()
        require("config.lint")
      end },
    { "rshkarin/mason-nvim-lint",
      dependencies = { "mfussenegger/nvim-lint" },
      opts = { automatic_installation = true } },
    -- Formatter
    { "stevearc/conform.nvim",
      config = function()
        require("config.conform")
      end  },
    { "zapling/mason-conform.nvim", opts = {} },
    -- CMP
    { "saghen/blink.cmp", event = { "BufReadPost", "BufNewFile" }, version = "1.*",
      -- build = "cargo build --release",
      dependencies = {
        { "xzbdmw/colorful-menu.nvim", opt = {} },
        { "saghen/blink.compat" },
        { "rafamadriz/friendly-snippets", version = "v2.*" },
        { "erooke/blink-cmp-latex" },
        { "alexandre-abrioux/blink-cmp-npm.nvim" },
        { "disrupted/blink-cmp-conventional-commits" },
        { "Dynge/gitmoji.nvim", ft = "gitcommit",
          config = function()
            require("gitmoji").setup({})
          end },
        { "moyiz/blink-emoji.nvim" },
        -- { "archie-judd/blink-cmp-words" },
        { "scillidan/blink-cmp-stardict" },
        { "ribru17/blink-cmp-spell" },
        { "mikavilpas/blink-ripgrep.nvim" },
        { "dynamotn/blink-cmp-zellij" },
      },
      config = function()
        require("blink.cmp").setup(require("config.blink"))
        vim.api.nvim_set_hl(0, "BlinkCmpKindDict", { default = false, fg = "#92FFB8" })
      end },
    -- Snippet
    { "L3MON4D3/LuaSnip", version = "v2.*",
      dependencies = { "rafamadriz/friendly-snippets", "benfowler/telescope-luasnip.nvim" },
      config = require("config.luasnip") },

    -- Markdown
    { "rogue-87/inlyne.nvim", opts = {} },
    { "Nedra1998/nvim-mdlink", opts = { keymap = true, cmp = true } },
    { "tttol/md-outline.nvim", opts = { auto_open = false} },
    { "AntonVanAssche/md-headers.nvim", version = "*", ft = { "markdown" },
      config = function()
        require("config.md_headers")
      end },
    { "epwalsh/obsidian.nvim", enabled = false, version = "*", ft = "markdown",
      dependencies = { "nvim-lua/plenary.nvim" },
      config = function()
        require("config.obsidian")
      end },
    -- CSV
    { "hat0uma/csvview.nvim",
      opts = {
	      parser = { comments = { "#", "//" } },
        keymaps = require("config.keys.csvview") },
      cmd = require("config.cmd.csvview") },
    -- Typst
    { "chomosuke/typst-preview.nvim", version = "1.*", ft = "typst",
      opts = {
        dependencies_bin = { tinymist = vim.fn.exepath("tinymist") },
        -- dependencies_bin = is_windows and { tinymist = 'tinymist.cmd' } or { tinymist = 'tinymist' },
      } },
    -- LaTeX
    { "itsfernn/vimtex-follow", lazy = false,
      dependencies = { "lervag/vimtex" },
      config = function()
        require("config.vimtex_follow")
      end },
    { "iurimateus/luasnip-latex-snippets.nvim",
      dependencies = { { "L3MON4D3/LuaSnip" }, { "lervag/vimtex", lazy = false } },
      config = function()
        require("luasnip-latex-snippets").setup() -- setup({ use_treesitter = true })
        require("luasnip").config.setup({ enable_autosnippets = false })
      end },
    { "aidavdw/bibcite.nvim",
      cmd = require("config.cmd.bibcite") },

    -- Explorer
    { "stevearc/oil.nvim", lazy = false,
      config = function()
        require("config.oil")
      end },
    { "refractalize/oil-git-status.nvim",
      dependencies = { "stevearc/oil.nvim" },
      config = function()
        require("config.oil_git_status")
      end },
    { "ingur/fzf-oil.nvim",
      dependencies = { "ibhagwan/fzf-lua", "stevearc/oil.nvim" },
      config = function()
        require("config.fzf_oil")
      end },
    { "mikavilpas/yazi.nvim", enabled = false, version = "*", event = "VeryLazy",
      dependencies = { { "nvim-lua/plenary.nvim", lazy = true } },
      config = function()
        require("config.yazi")
      end,
      init = function()
        vim.g.loaded_netrwPlugin = 1
      end  },
    -- Buffer
    { "leath-dub/snipe.nvim", opts = {} },
    { "lewis6991/gitsigns.nvim", opts = {} },
    -- { "lewis6991/gitsigns.nvim", opts = {
    --   on_attach = function(bufnr)
    --     local gs = require("gitsigns")
    --     vim.keymap.set("n", "<leader>hs", gs.stage_hunk, { buffer = bufnr, desc = "Stage hunk" })
    --     vim.keymap.set("v", "<leader>hs", function()
    --       gs.stage_hunk({ vim.fn.line("."), vim.fn.line("v") })
    --     end, { buffer = bufnr, desc = "Stage selected lines" })
    --   end,
    -- } },
    { "olivgr/winbarbuf.nvim",
      config = function()
        require("winbarbuf").setup()
      end },
    -- Window
    { "sindrets/winshift.nvim", opts = {} },
    -- Session
    { "rmagatti/auto-session", lazy = false,
      config = function()
        require("config.auto_session")
      end,
      init = function()
        vim.o.sessionoptions = "blank,buffers,curdir,folds,help,tabpages,winsize,winpos,terminal,localoptions"
      end },
    { "natecraddock/workspaces.nvim", opts = { hooks = { open = { "Telescope find_files" } } } },

    -- Bookmark
    { "otavioschwanck/arrow.nvim",
      dependencies = { "nvim-mini/mini.icons" },
      config = function()
        require("config.arrow")
      end },
    { "heilgar/bookmarks.nvim",
      dependencies = { "kkharji/sqlite.lua", "nvim-telescope/telescope.nvim", "nvim-lua/plenary.nvim" },
      config = function()
        require("bookmarks").setup({
          default_mappings = true,
          db_path = vim.fn.stdpath("data") .. "/bookmarks.db"
        })
        require("telescope").load_extension("bookmarks")
      end,
      cmd = require("config.cmd.bookmarks") },
    -- Diff
    { "esmuellert/codediff.nvim", cmd = "CodeDiff", opts={} },
    -- Fold
    { "chrisgrieser/nvim-origami", event = "VeryLazy",
      dependencies = { "lewis6991/gitsigns.nvim" },
      config = function()
        require("config.origami")
      end,
      init = function()
        vim.opt.foldlevel = 99
        vim.opt.foldlevelstart = 99
      end },
    -- Goto
    { "dnlhc/glance.nvim", cmd = "Glance",
      config = function()
        require("config.glance")
      end },
    -- Indent
    { "nmac427/guess-indent.nvim",
      config = function()
        require("guess-indent").setup()
      end },
    -- Multiple cursors
    { "jake-stewart/multicursor.nvim", branch = "1.0",
      dependencies = { "folke/which-key.nvim" },
      config = function()
        require("config.multicursor").setup()
      end },
    -- Replace
    { "MagicDuck/grug-far.nvim", opts = {} },
    { "cshuaimin/ssr.nvim", module = "ssr" },
    -- Save
    { "Pocco81/auto-save.nvim",
      config = function()
        local auto_save = require("auto-save")
        auto_save.setup({
          condition = function(buf)
            return not require("luasnip").in_snippet()
          end,
        })
        auto_save.off()
      end },
    { "vladdoster/remember.nvim", opts = { open_folds = true } },
    -- Shift
    { "DRoma82/add-subtract-ex.nvim", opts= { keys = require("config.keys.add_subtract_ex") } },
    -- Sort
    { "mtrajano/tssorter.nvim", version = "*", opts = {} },
    -- Yank
    { "nemanjamalesija/smart-paste.nvim", event = "VeryLazy", opts = {} },

    -- mini.nvim
    { "nvim-mini/mini.icons", version = "*", opts = {} },
    { "nvim-mini/mini.statusline", version = "*",
      config = function()
        require("config.mini_statusline")
      end },
    { "nvim-mini/mini.bracketed", version = '*',
      config = function()
        require('mini.bracketed').setup()
      end },
    { "nvim-mini/mini.cursorword", version = "*", opts = {} },
    { "nvim-mini/mini.pairs", version = "*",
      config = function()
        require("config.mini_pairs")
      end },
    { "nvim-mini/mini.move", version = "*",
      opts = {
      	mappings = require("config.keys.mini_move"),
        options = { reindent_linewise = true } } },
    { "nvim-mini/mini.align", version = "*",
      config = function()
        require("mini.align").setup()
      end },
    { "nvim-mini/mini.surround", version = "*",
      config = function()
        require("mini.surround").setup()
      end },
    { "nvim-mini/mini.comment", version = "*",
      config = function()
        require("mini.comment").setup()
      end },
    { "nvim-mini/mini.trailspace", version = "*",
      config = function()
        require("mini.trailspace").setup()
        vim.api.nvim_create_user_command("TrimSpaces", function()
          require("mini.trailspace").trim()
        end, { desc = "Trim trailing spaces" })
        vim.api.nvim_create_user_command("TrimLastLines", function()
          require("mini.trailspace").trim_last_lines()
        end, { desc = "Trim last lines" })
      end },
    { "nvim-mini/mini.splitjoin", version = "*",
      opts = { mappings = require("config.keys.mini_splitjoin") } },
    { "nvim-mini/mini.diff", version = "*",
      config = function()
        require("mini.diff").setup()
      end },
    { "nvim-mini/mini-git", version = "*", main = "mini.git",
      config = function()
        require("mini.git").setup()
      end },

    -- telescope.nvim
    { "nvim-telescope/telescope.nvim", branch = "0.1.x",
      dependencies = { "nvim-lua/plenary.nvim" },
      config = function()
        require("config.telescope")
      end },
    { "2kabhishek/seeker.nvim", cmd = { "Seeker" },
        opts = { picker_provider = "telescope" } },
    { "jonarrien/telescope-cmdline.nvim" },
    { "tsakirist/telescope-lazy.nvim" },
    { "polirritmico/telescope-lazy-plugins.nvim" },
    { "smartpde/telescope-recent-files" },
    { "debugloop/telescope-undo.nvim" },
    { "jvgrootveld/telescope-zoxide",
    	dependencies = { "nvim-lua/popup.nvim" } },
    -- Console
    { "akinsho/toggleterm.nvim", version = "*",
      config = function()
        require("config.toggleterm")
        require("config.keys.toggleterm")
        require("config.scooter")
      end },
    -- DAP
    { "mfussenegger/nvim-dap", lazy = VaryLazy,
    	dependencies = { "jbyuki/one-small-step-for-vimkind" },
      config = function()
        require("config.dap")
      end },
    { "theHamsta/nvim-dap-virtual-text", opts = {} },
    { "rcarriga/nvim-dap-ui",
      dependencies = { "mfussenegger/nvim-dap", "nvim-neotest/nvim-nio" },
      config = function()
        require("config.dapui")
      end },
    -- Debug
    { "folke/trouble.nvim", opts = {}, cmd = "Trouble" },
    { "mfussenegger/nvim-dap-python", ft = { "python" },
      cond = vim.fn.has("unix") == 1,
      dependencies = { "mfussenegger/nvim-dap", "rcarriga/nvim-dap-ui" },
      config = function()
        local python_path = "~/.local/share/nvim/mason/packages/debugpy/venv/bin/python"
        require("dap-python").setup(python_path)
      end },
    -- Development
    { "scillidan/docset.nvim",
      dependencies = { "ibhagwan/fzf-lua" },
      config = function()
        require("config.docset")
      end },
    { "scillidan/devdocs.nvim",
      dependencies = { "ibhagwan/fzf-lua" },
      config = function()
        require("config.devdocs")
      end },
    { "Wansmer/symbol-usage.nvim", event = 'BufReadPre',
      config = function()
        require('symbol-usage').setup()
      end },
    { "S1M0N38/love2d.nvim", enabled = false, event = "VeryLazy", opts = {} },
    { "Mathijs-Bakker/godotdev.nvim",
      dependencies = { "nvim-lspconfig", "nvim-dap", "nvim-dap-ui", "nvim-treesitter" } },
    -- LLM
    { "piersolenski/wtf.nvim",
      dependencies = { "nvim-lua/plenary.nvim", "MunifTanjim/nui.nvim", "nvim-telescope/telescope.nvim" },
      opts = {} },
    { "nickjvandyke/opencode.nvim", enabled = false,
      config = function()
        vim.g.opencode_opts = {}
        vim.o.autoread = true
      end },
    { "zgs225/pi2.nvim", enabled = false,
      -- dependencies = { "MeanderingProgrammer/render-markdown.nvim", "HakonHarnes/img-clip.nvim" },
      config = function()
      	require("config.pi")
      	require("config.keys.pi")
      end },
    { "TabbyML/vim-tabby", enabled = false, lazy = false,
      dependencies = { "neovim/nvim-lspconfig" },
      init = function()
        -- bun add -g tabby-agent@latest
        vim.g.tabby_agent_start_command = {"tabby-agent", "--stdio"}
        vim.g.tabby_inline_completion_trigger = "auto"
      end },
    -- Git
    { "chojs23/ec",
      keys = require("config.keys.ec") },
    -- Misc
    { "vodchella/hodur.nvim",
      config = function()
        require("config.keys.hodur")
      end },
    { "ZWindL/orphans.nvim", opts = {} },
    { "scillidan/stardict.nvim",
      config = function()
        require("config.stardict")
      end },
    { "y2w8/neolij.nvim",
      cond = function()
        return os.getenv("ZELLIJ") ~= nil
      end,
      event = "VeryLazy",
      opts = {},
      keys = require("config.keys.neolij") },
    { "jaipandya/vimninja.nvim", event = "VeryLazy",
      opts = {} },
    rocks = { enabled = true }
  }
)
