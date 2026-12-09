return {
  -- Colorscheme: VSCode Dark Modern colors, geohot's editor look. His theme
  -- repo (github.com/geohot/omarchy-boring-theme) is a pure black terminal plus
  -- vscode.json = "Dark Modern". transparent keeps the terminal's black behind
  -- the code. Never tokyonight. `hotz` (his 2013 xterm vimrc) is in colors/.
  {
    "Mofiqul/vscode.nvim",
    lazy = false,
    priority = 1000,
    config = function()
      require("vscode").setup({
        style = "dark",
        transparent = true,
        -- StatusLine keeps a #373737 fill even when transparent; lualine's
        -- middle section draws on it
        group_overrides = { StatusLine = { bg = "NONE" } },
      })
      require("theme").apply() -- vscode, or solarized8 in light mode (lua/theme.lua)
    end,
  },
  -- Light mode (Cmd+Shift+K): ecnerwala's solarized8, loaded on :colorscheme
  { "lifepillar/vim-solarized8", branch = "neovim", lazy = true },

  -- Status bar along the bottom, VSCode-style: mode, branch, diagnostics, file, position
  {
    "nvim-lualine/lualine.nvim",
    event = "VeryLazy", -- drawn right after the first screen, not before it
    opts = {
      options = {
        -- vscode.nvim's theme; with transparent on, the middle bar has no
        -- background, so it sits on the terminal's black
        theme = require("theme").lualine(), -- solarized_light in light mode
        globalstatus = true,
        icons_enabled = false,
        component_separators = "|",
        section_separators = "",
      },
    },
  },

  -- Treesitter for parser installation (nvim 0.11+ has built-in highlighting)
  {
    "nvim-treesitter/nvim-treesitter",
    build = ":TSUpdate",
    lazy = false,
    branch = "main",
    config = function()
      require("nvim-treesitter").setup()
      local parsers = {
        "lua", "python", "rust", "c", "cpp", "cuda", "javascript", "typescript", "bash",
        "markdown", "markdown_inline", "vimdoc", "toml", "yaml", "json",
      }
      require("nvim-treesitter").install(parsers):await(function()
        -- ensure installed before enabling highlight
      end)

      -- Enable highlighting + indent on supported filetypes
      vim.api.nvim_create_autocmd("FileType", {
        callback = function(args)
          local ft = args.match
          local lang = vim.treesitter.language.get_lang(ft) or ft
          if pcall(vim.treesitter.language.add, lang) then
            pcall(vim.treesitter.start, args.buf, lang)
            vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
          end
        end,
      })
    end,
  },

  -- Textobjects (main branch: no configs.setup, bind keys directly)
  {
    "nvim-treesitter/nvim-treesitter-textobjects",
    branch = "main",
    dependencies = { "nvim-treesitter/nvim-treesitter" },
    event = "VeryLazy",
    config = function()
      local select = require("nvim-treesitter-textobjects.select")
      local move = require("nvim-treesitter-textobjects.move")

      local sel_map = {
        ["af"] = "@function.outer",
        ["if"] = "@function.inner",
        ["ac"] = "@class.outer",
        ["ic"] = "@class.inner",
        ["aa"] = "@parameter.outer",
        ["ia"] = "@parameter.inner",
      }
      for lhs, capture in pairs(sel_map) do
        vim.keymap.set({ "x", "o" }, lhs, function()
          select.select_textobject(capture, "textobjects")
        end, { desc = "TS select " .. capture })
      end

      local next_start = { ["]f"] = "@function.outer", ["]c"] = "@class.outer" }
      for lhs, capture in pairs(next_start) do
        vim.keymap.set({ "n", "x", "o" }, lhs, function()
          move.goto_next_start(capture, "textobjects")
        end, { desc = "TS next " .. capture })
      end

      local prev_start = { ["[f"] = "@function.outer", ["[c"] = "@class.outer" }
      for lhs, capture in pairs(prev_start) do
        vim.keymap.set({ "n", "x", "o" }, lhs, function()
          move.goto_previous_start(capture, "textobjects")
        end, { desc = "TS prev " .. capture })
      end
    end,
  },

  -- Telescope fuzzy finder. On release tags, not the 0.1.x branch: 0.1.x
  -- stopped at 2024-05-23 and its previewer calls nvim-treesitter.configs,
  -- which the treesitter main branch deleted. v0.2 calls vim.treesitter.start.
  {
    "nvim-telescope/telescope.nvim",
    version = "*",
    dependencies = { "nvim-lua/plenary.nvim" },
    keys = {
      { "<leader>ff", "<cmd>Telescope find_files<cr>", desc = "Find files (cwd)" },
      { "<leader>fg", "<cmd>Telescope live_grep<cr>", desc = "Live grep (cwd)" },
      { "<leader>fb", "<cmd>Telescope buffers<cr>", desc = "Buffers" },
      { "<leader>fh", "<cmd>Telescope help_tags<cr>", desc = "Help tags" },
      { "<leader>fk", "<cmd>Telescope keymaps<cr>", desc = "Keymaps (command palette)" },
      { "<leader>fs", "<cmd>Telescope lsp_document_symbols<cr>", desc = "Symbols in file" },
      {
        "<leader>fd",
        function()
          require("telescope.builtin").find_files({ cwd = vim.fn.expand("%:p:h") })
        end,
        desc = "Find files (current file's dir)",
      },
      {
        "<leader>fD",
        function()
          require("telescope.builtin").live_grep({ cwd = vim.fn.expand("%:p:h") })
        end,
        desc = "Live grep (current file's dir)",
      },
      -- Super+P. ghostty turns cmd+p into CSI-u (ESC[112;9u), nvim decodes it as
      -- <D-p>. Same reason as <D-b>: it lives in `keys` so it triggers the load.
      {
        "<D-p>",
        function() require("dirpick").files() end,
        mode = { "n", "i", "v" },
        desc = "Find files (current file's dir, C-o walks up)",
      },
      {
        "<leader>fp",
        function() require("dirpick").files() end,
        desc = "Find files (current file's dir, C-o walks up)",
      },
    },
  },

  -- Mason for LSP server management
  {
    "williamboman/mason.nvim",
    opts = {},
  },

  {
    "williamboman/mason-lspconfig.nvim",
    dependencies = { "williamboman/mason.nvim" },
    opts = {
      ensure_installed = { "pyright", "ruff" },
      -- The vim.lsp.enable list below is the one place servers get turned on.
      -- Left on, this also starts every server mason has installed, so an old
      -- one sitting in mason would attach next to its replacement.
      automatic_enable = false,
    },
  },

  -- LSP (using new vim.lsp.config API for nvim 0.11+)
  {
    "neovim/nvim-lspconfig",
    event = { "BufReadPre", "BufNewFile" }, -- not on an empty start
    dependencies = {
      "williamboman/mason.nvim",
      "williamboman/mason-lspconfig.nvim",
      "saghen/blink.cmp",
    },
    config = function()
      -- Advertise blink's completion capabilities (snippets, resolve for docs)
      -- to every server.
      vim.lsp.config("*", {
        capabilities = require("blink.cmp").get_lsp_capabilities(),
      })

      -- pyright defaults to whatever `python` is on PATH, which for a uv project
      -- is never the one holding your dependencies. Without pythonPath it can
      -- complete stdlib and nothing else: `import torch` resolves, `torch.`
      -- returns zero items. Point it at the project venv explicitly. Activating
      -- the venv in the shell first does NOT fix this - pyright ignores
      -- VIRTUAL_ENV unless it is handed a pythonPath.
      --
      -- pyright must be >= 1.1.414: 1.1.409 leaves zeros and tensor out of
      -- `torch.` completion (measured against torch 2.15). :MasonUpdate.
      local function venv_python(root)
        if not root then return nil end
        local candidates = { "/.venv/bin/python", "/venv/bin/python", "/.venv/Scripts/python.exe" }
        for _, rel in ipairs(candidates) do
          local path = root .. rel
          if vim.uv.fs_stat(path) then return path end
        end
        local active = vim.env.VIRTUAL_ENV
        if active and vim.uv.fs_stat(active .. "/bin/python") then
          return active .. "/bin/python"
        end
        return nil
      end

      vim.lsp.config("pyright", {
        settings = {
          pyright = { disableOrganizeImports = true },
          -- analysis.ignore = "*" silences pyright's diagnostics (ruff owns
          -- linting here). It does not affect completion.
          python = { analysis = { ignore = { "*" } } },
        },
        -- Must be on_init mutating client.settings, not before_init mutating
        -- config.settings: pyright pulls its config with workspace/configuration
        -- and nvim answers that from client.settings. Setting it on the config
        -- table looks right in :lua print() and never reaches the server - the
        -- reply to section "python" comes back holding only `analysis`.
        on_init = function(client)
          local py = venv_python(client.root_dir)
          if not py then return end
          client.settings = vim.tbl_deep_extend("force", client.settings or {}, {
            python = { pythonPath = py },
          })
          client:notify("workspace/didChangeConfiguration", { settings = client.settings })
        end,
      })

      -- ruff reports only code that will break: syntax errors (E9, F7), bad
      -- comparisons (F63), undefined names (F82). No style suggestions like
      -- "do not assign a lambda" (Samit's call). Editor settings beat a
      -- project's ruff.toml here (ruff's default configurationPreference is
      -- editorFirst). Lines run to 150 characters (tinygrad's limit) when
      -- formatting with <leader>cf.
      vim.lsp.config("ruff", {
        init_options = {
          settings = { lineLength = 150, lint = { select = { "E9", "F63", "F7", "F82" } } },
        },
      })

      -- clangd is Apple's, from the command line tools (/usr/bin/clangd).
      -- Multi-file C needs a compile_commands.json for includes: `bear -- make`.
      vim.lsp.enable({ "pyright", "ruff", "clangd" })

      -- Errors inline at the end of the line, worst first
      vim.diagnostic.config({ virtual_text = true, severity_sort = true })

      -- No format on save (Samit's call). Formatting is manual: <leader>cf or
      -- Shift+Option+F, VSCode's Format Document. ruff formats python, clangd
      -- formats C/C++ (by the repo's .clang-format when there is one).

      -- :PyEnv - what interpreter did pyright actually resolve? If this says
      -- "no venv found", third-party completion will be empty no matter what
      -- you type; the file is outside a project that has a .venv.
      vim.api.nvim_create_user_command("PyEnv", function()
        local found = false
        for _, c in ipairs(vim.lsp.get_clients({ bufnr = 0 })) do
          if c.name == "pyright" then
            found = true
            local py = ((c.settings or {}).python or {}).pythonPath
            print("pyright root: " .. tostring(c.root_dir))
            print("interpreter:  " .. (py or "NOT SET - no venv found, stdlib only"))
          end
        end
        if not found then print("pyright is not attached to this buffer") end
      end, { desc = "Show the interpreter pyright resolved" })

      -- LSP keymaps, vim and VSCode names side by side
      vim.api.nvim_create_autocmd("LspAttach", {
        callback = function(event)
          local map = function(lhs, rhs, desc)
            vim.keymap.set("n", lhs, rhs, { buffer = event.buf, desc = desc })
          end
          map("gd", vim.lsp.buf.definition, "Go to definition")
          map("<F12>", vim.lsp.buf.definition, "Go to definition")
          -- nowait: nvim 0.11+ ships grr/grn/gra/gri/grt/grx, so a bare `gr`
          -- would otherwise sit out timeoutlen waiting for a second key.
          vim.keymap.set("n", "gr", vim.lsp.buf.references, { buffer = event.buf, nowait = true, desc = "References" })
          map("<S-F12>", vim.lsp.buf.references, "References")
          map("K", vim.lsp.buf.hover, "Hover docs")
          map("<F2>", vim.lsp.buf.rename, "Rename symbol")
          map("<leader>rn", vim.lsp.buf.rename, "Rename symbol")
          map("<leader>ca", vim.lsp.buf.code_action, "Code action")
          map("<leader>cf", function() vim.lsp.buf.format({ async = false }) end, "Format file")
          map("<M-F>", function() vim.lsp.buf.format({ async = false }) end, "Format file")
          map("<leader>ci", function()
            vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = event.buf }), { bufnr = event.buf })
          end, "Toggle inlay hints")
        end,
      })
    end,
  },

  -- Completion: blink.cmp replaces nvim-cmp + its six source/snippet plugins.
  -- Docs for the highlighted item open beside the menu, VSCode-style, and
  -- signature help shows the parameters while you type a call.
  {
    "saghen/blink.cmp",
    version = "1.*",
    opts = {
      keymap = {
        -- Enter accepts; preselect means the first item is already highlighted.
        preset = "enter",
        -- Tab accepts too, as in VSCode; outside the menu it jumps snippet
        -- fields, then falls back to a plain Tab.
        ["<Tab>"] = { "accept", "snippet_forward", "fallback" },
        ["<C-y>"] = { "select_and_accept" },
      },
      completion = {
        -- Moving through the menu previews nothing in the buffer.
        list = { selection = { preselect = true, auto_insert = false } },
        documentation = { auto_show = true, auto_show_delay_ms = 200 },
      },
      signature = { enabled = true },
      fuzzy = { implementation = "prefer_rust_with_warning" },
    },
  },

  -- Auto-close brackets and quotes
  {
    "echasnovski/mini.pairs",
    version = false,
    event = "InsertEnter",
    opts = {},
  },

  -- Git: change bars in the gutter, blame for the current line at its end
  -- (GitLens-style), hunk navigation and staging.
  {
    "lewis6991/gitsigns.nvim",
    event = { "BufReadPre", "BufNewFile" },
    opts = {
      current_line_blame = true,
      on_attach = function(buf)
        local gs = require("gitsigns")
        local map = function(lhs, rhs, desc)
          vim.keymap.set("n", lhs, rhs, { buffer = buf, desc = desc })
        end
        map("]h", function() gs.nav_hunk("next") end, "Next git hunk")
        map("[h", function() gs.nav_hunk("prev") end, "Prev git hunk")
        map("<leader>gb", gs.blame_line, "Blame line (full)")
        map("<leader>gh", gs.stage_hunk, "Stage hunk")
        map("<leader>gr", gs.reset_hunk, "Reset hunk")
        map("<leader>gp", gs.preview_hunk, "Preview hunk")
      end,
    },
  },

  -- snacks: lazygit in a float, images in the terminal, and big-file
  -- protection (huge CSV/JSON open without treesitter and LSP grinding). No
  -- indent guides, no scope line, no highlight on other uses of the word
  -- under the cursor (Samit's call).
  {
    "folke/snacks.nvim",
    priority = 1000,
    lazy = false,
    opts = {
      bigfile = { enabled = true },
      -- Opening an image (Cmd+B, Enter on a .png/.jpg) shows the picture, over the
      -- kitty graphics protocol that ghostty/cmux speak. Over ssh snacks sends
      -- the bytes instead of a path. Non-PNG formats need ImageMagick.
      image = { enabled = true },
      lazygit = { enabled = true },
    },
    keys = {
      { "<leader>gg", function() Snacks.lazygit() end, desc = "lazygit" },
    },
  },

  -- Debugger with VSCode's F-keys. Python goes through debugpy via
  -- `uv run --with debugpy`, so nothing to install per project; the program
  -- runs on the project's .venv. C/C++ use Apple's lldb-dap from the command
  -- line tools against the binary Cmd+R builds in /tmp.
  {
    "mfussenegger/nvim-dap",
    dependencies = {
      "rcarriga/nvim-dap-ui",
      "nvim-neotest/nvim-nio",
      "mfussenegger/nvim-dap-python",
    },
    keys = {
      { "<F5>", function() require("dap").continue() end, desc = "Debug: start/continue" },
      { "<S-F5>", function() require("dap").terminate() end, desc = "Debug: stop" },
      { "<F9>", function() require("dap").toggle_breakpoint() end, desc = "Debug: toggle breakpoint" },
      { "<F10>", function() require("dap").step_over() end, desc = "Debug: step over" },
      { "<F11>", function() require("dap").step_into() end, desc = "Debug: step into" },
      { "<S-F11>", function() require("dap").step_out() end, desc = "Debug: step out" },
      { "<leader>db", function() require("dap").toggle_breakpoint() end, desc = "Toggle breakpoint" },
      { "<leader>dc", function() require("dap").continue() end, desc = "Start/continue" },
      { "<leader>dn", function() require("dap").step_over() end, desc = "Step over" },
      { "<leader>di", function() require("dap").step_into() end, desc = "Step into" },
      { "<leader>do", function() require("dap").step_out() end, desc = "Step out" },
      { "<leader>dq", function() require("dap").terminate() end, desc = "Stop" },
      { "<leader>du", function() require("dapui").toggle() end, desc = "Toggle debug panels" },
      { "<leader>de", function() require("dapui").eval() end, mode = { "n", "x" }, desc = "Eval expression" },
    },
    config = function()
      local dap, dapui = require("dap"), require("dapui")
      dapui.setup()
      dap.listeners.before.attach.dapui_config = dapui.open
      dap.listeners.before.launch.dapui_config = dapui.open
      dap.listeners.before.event_terminated.dapui_config = dapui.close
      dap.listeners.before.event_exited.dapui_config = dapui.close

      require("dap-python").setup("uv")

      dap.adapters.lldb = {
        type = "executable",
        command = vim.trim(vim.fn.system({ "xcrun", "-f", "lldb-dap" })),
        name = "lldb",
      }
      dap.configurations.c = {
        {
          name = "Debug /tmp/<file> (build it with Cmd+R first)",
          type = "lldb",
          request = "launch",
          program = function() return "/tmp/" .. vim.fn.expand("%:t:r") end,
          cwd = "${workspaceFolder}",
          stopOnEntry = false,
        },
      }
      dap.configurations.cpp = dap.configurations.c
    end,
  },

  -- Jupyter notebooks: open .ipynb as plain python via jupytext
  -- Requires: uv tool install jupytext  (or: pipx install jupytext)
  {
    "GCBallesteros/jupytext.nvim",
    lazy = false,
    opts = {
      style = "hydrogen",
      output_extension = "auto",
      force_ft = nil,
    },
  },

  -- File tree (vscode-like sidebar, ASCII only)
  {
    "nvim-neo-tree/neo-tree.nvim",
    branch = "v3.x",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "MunifTanjim/nui.nvim",
    },
    keys = {
      { "<leader>t", "<cmd>Neotree toggle<cr>", desc = "Toggle file tree" },
      { "<leader>T", "<cmd>Neotree reveal<cr>", desc = "Reveal current file in tree" },
      -- Cmd+B, VSCode's sidebar toggle. ghostty sends it as CSI-u; cmux's own
      -- sidebar toggle moved to cmd+ctrl+b to free it.
      { "<D-b>", "<cmd>Neotree toggle<cr>", mode = { "n", "i" }, desc = "Toggle file tree" },
      -- Ctrl+T works over ssh and in any terminal, no CSI-u plumbing. Normal
      -- mode only: <C-t> in insert mode indents the line, which is worth keeping.
      { "<C-t>", "<cmd>Neotree toggle<cr>", mode = "n", desc = "Toggle file tree" },
    },
    opts = {
      enable_git_status = true,
      enable_diagnostics = true,
      default_component_configs = {
        indent = {
          with_markers = true,
          indent_marker = "|",
          last_indent_marker = "`",
          with_expanders = true,
          expander_collapsed = "+",
          expander_expanded = "-",
        },
        icon = {
          folder_closed = "+",
          folder_open = "-",
          folder_empty = ".",
          default = " ",
        },
        modified = { symbol = "*" },
        git_status = {
          symbols = {
            added = "+", modified = "~", deleted = "-", renamed = ">",
            untracked = "?", ignored = "i", unstaged = "u", staged = "s", conflict = "!",
          },
        },
      },
      window = {
        width = 32,
        mappings = { ["<space>"] = "none" },
      },
      filesystem = {
        follow_current_file = { enabled = true },
        use_libuv_file_watcher = true,
        filtered_items = {
          hide_dotfiles = false,
          hide_gitignored = false,
        },
      },
    },
  },
}
