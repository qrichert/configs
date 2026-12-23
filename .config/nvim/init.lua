-- Source Vim configuration file. By keeping the "generic" config in
-- Vim Script, we can re-use the same file for Vim and IdeaVim.
vim.cmd.source(vim.fs.joinpath(vim.fn.stdpath("config"), "vimrc.vim"))

-- Faster startup times (experimental).
vim.loader.enable(true)

-- Persist extra column before line numbers (for signs).
vim.opt.signcolumn = "yes:1"

-- Use Neovim highlight groups instead of the host terminal's cursor colors.
-- The TUI uses each group's background color and ignores its foreground color.
vim.opt.guicursor = {
  "n-v-c-sm:block-Cursor",
  "i-ci-ve:ver25-Cursor",
  "r-cr-o:hor20-Cursor",
  "t:block-blinkon500-blinkoff500-TermCursor",
}

-- Highlight-on-yank.
local ui_group = vim.api.nvim_create_augroup("UserInterface", { clear = true })
vim.api.nvim_create_autocmd("TextYankPost", {
  group = ui_group,
  callback = function()
    -- TODO: Remove the fallback when upgrading to Neovim 0.13.
    (vim.hl.hl_op or vim.hl.on_yank)()
  end,
})

-- Normal-looking terminal.
vim.api.nvim_create_autocmd("TermOpen", {
  group = ui_group,
  callback = function()
    vim.opt_local.number = false
    vim.opt_local.relativenumber = false
  end,
})

-- Filetypes
vim.filetype.add({
  extension = {
    caddy = "caddy",
  },
  filename = {
    Caddyfile = "caddy",
  },
})

-- END OF MINIMAL CONFIG --

-- Run formatters based on file type.
local function smart_format()
  local filetype = vim.bo.filetype
  local filepath = vim.fn.expand("%:p")

  local label
  local cmds
  local system_opts = { text = true }

  if filetype == "rust" then
    label = "rustfmt"
    cmds = { { "rustfmt", "--emit=stdout" } }
    system_opts.cwd = vim.fs.dirname(filepath)
    local manifest = vim.fs.find("Cargo.toml", { path = system_opts.cwd, upward = true })[1]
    if manifest then
      -- Cargo resolves package editions, including workspace inheritance.
      local ok, edition = pcall(function()
        local result = vim
          .system({
            "cargo",
            "metadata",
            "--no-deps",
            "--offline",
            "--format-version",
            "1",
            "--manifest-path",
            manifest,
          }, { text = true, cwd = system_opts.cwd })
          :wait()
        assert(result.code == 0, result.stderr)
        for _, package in ipairs(vim.json.decode(result.stdout).packages) do
          if vim.uv.fs_realpath(package.manifest_path) == vim.uv.fs_realpath(manifest) then
            return package.edition
          end
        end
        error("Cargo metadata did not contain the current package")
      end)
      if not ok then
        vim.notify("rustfmt: cannot determine the package edition: " .. edition, vim.log.levels.ERROR)
        return
      end
      vim.list_extend(cmds[1], { "--edition", edition })
    end
  elseif filetype == "python" then
    label = "ruff format"
    cmds = {
      { "ruff", "check", "--fix", "--extend-select=I", "--extend-select=D300", filepath },
      { "ruff", "format", filepath },
    }
  elseif
    filetype == "javascript"
    or filetype == "javascriptreact"
    or filetype == "typescript"
    or filetype == "typescriptreact"
    or filetype == "html"
    or filetype == "css"
    or filetype == "yaml"
    or filetype == "json"
  then
    label = "oxfmt"
    cmds = {
      {
        "bunx",
        "--bun",
        "oxfmt@latest",
        "--write",
        "--config",
        vim.fs.joinpath(vim.fn.stdpath("config"), "oxfmt.json"),
        filepath,
      },
    }
  elseif filetype == "markdown" then
    label = "oxfmt + normalize-punctuation"
    cmds = {
      {
        "bunx",
        "--bun",
        "oxfmt@latest",
        "--write",
        "--config",
        vim.fs.joinpath(vim.fn.stdpath("config"), "oxfmt.json"),
        filepath,
      },
      { "normalize-punctuation", filepath },
    }
  elseif filetype == "lua" then
    label = "stylua"
    cmds = { { "stylua", "--indent-type=spaces", "--indent-width=2", filepath } }
  else
    vim.notify("No formatter configured for filetype: " .. filetype, vim.log.levels.WARN)
    return
  end

  vim.cmd("write")

  if filetype == "rust" then
    -- Stdin avoids recursively formatting files declared by `mod`.
    system_opts.stdin = table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), "\n") .. "\n"
  end

  local errors = {}
  for _, cmd in ipairs(cmds) do
    local ok, obj = pcall(function()
      return vim.system(cmd, system_opts):wait()
    end)
    if not ok then
      table.insert(errors, cmd[1] .. ": " .. obj)
    elseif obj.code ~= 0 then
      local detail = obj.stderr ~= "" and obj.stderr or obj.stdout
      table.insert(errors, cmd[1] .. " exited with code " .. obj.code .. ": " .. detail)
    elseif filetype == "rust" then
      local lines = vim.split(obj.stdout, "\n", { plain = true })
      if lines[#lines] == "" then
        table.remove(lines)
      end
      vim.api.nvim_buf_set_lines(0, 0, -1, false, lines)
      vim.cmd("write")
    end
  end

  vim.cmd("edit")
  vim.schedule(function()
    if #errors == 0 then
      vim.api.nvim_echo({ { '"' .. label .. '" OK', "Normal" } }, false, {})
    else
      vim.notify(label .. " failed:\n" .. table.concat(errors, "\n"), vim.log.levels.ERROR)
    end
  end)
end

vim.keymap.set("n", "<Leader>xf", smart_format, { desc = "Smart formatter." })

--- Plugins ---

-- Note: Add this Cron job to keep plugins up-to-date:
-- ## Update Nvim plugins
-- @daily nvim --headless "+Lazy! sync" +qa

-- Bootstrap lazy.nvim.
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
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

-- Make sure to setup `mapleader` and `maplocalleader` before
-- loading lazy.nvim so that mappings are correct.
-- This is also a good place to setup other settings (vim.opt)
-- vim.g.mapleader = " " -- Set in `vimrc.vim`.
-- vim.g.maplocalleader = "\\"

-- Setup lazy.nvim.
require("lazy").setup({
  spec = {
    -- add your plugins here

    -- `lazy = true` → Load this only if something asks for it.
    -- `event = "VeryLazy"` → Load this eventually, just not during startup.

    -- Switch between single-line and multiline forms of code.
    --
    -- - `gS` to split a one-liner into multiple lines
    -- - `gJ` (with the cursor on the first line of a block) to join a
    --   block into a single-line statement.
    { "AndrewRadev/splitjoin.vim", event = { "VeryLazy" } },

    -- Better `%`.
    --
    -- Detects blocks more accurately, and:
    -- - `%` Cycle through blocks.
    -- - `g%`/`z%` Go up/down a level.
    -- - `[%`/`]%` Go to previous/next block open/close.
    { "andymass/vim-matchup", event = { "BufReadPre" } },

    -- Emacs-like narrow region.
    --
    -- Trigger with `:NR`, Narrow Region (`:NR!` will narrow current
    -- window) or `<Leader>nr` (`<Leader>Nr` for current window).
    --
    -- Write changes back with `:w` or `:WR`, Widen Region (`:WR!` will
    -- also close the window or go back.)
    { "chrisbra/NrrwRgn", event = "VeryLazy" },

    {
      "derektata/lorem.nvim",
      event = "VeryLazy",
      config = function()
        require("lorem").opts({
          sentence_length = "mixed", -- using a default configuration
          comma_chance = 0.3, -- 30% chance to insert a comma
          max_commas = 2, -- maximum 2 commas per sentence
          debounce_ms = 200, -- default debounce time in milliseconds
        })
      end,
    },

    -- Reopen files at last edit position.
    {
      "farmergreg/vim-lastplace",
      lazy = false,
      init = function()
        vim.g.lastplace_open_folds = 0
      end,
    },

    -- Support for TODO comments.
    {
      "folke/todo-comments.nvim",
      event = "VeryLazy",
      dependencies = { "nvim-lua/plenary.nvim" },
      opts = {},
      config = function(_, opts)
        vim.keymap.set("n", "<Leader>t", "<Cmd>TodoFzfLua<CR>")
        require("todo-comments").setup(opts)
      end,
    },

    -- `fzf` integration (`:FzfLua`).
    --
    -- Dependencies:
    --  - fd-find
    --  - proximity-sort
    --  - ripgrep
    {
      "ibhagwan/fzf-lua",
      event = "VeryLazy",
      -- optional for icon support
      dependencies = { "nvim-tree/nvim-web-devicons" },
      opts = {
        -- Keep the `fzf` process running in the background allowing
        -- `:FzfLua resume` to restore the picker state entirely.
        "hide",
        fzf_colors = true,
        keymap = {
          -- Targets `fzf-lua`'s UI (preview windows, etc.).
          builtin = {
            ["<C-f>"] = "preview-page-down",
            ["<C-b>"] = "preview-page-up",
          },
          -- Targets `fzf`'s binary (the list of files).
          fzf = {
            ["ctrl-y"] = "select-all+accept",
            ["ctrl-u"] = "half-page-up",
            ["ctrl-d"] = "half-page-down",
            ["ctrl-x"] = "jump",
            -- Conflicts with `builtin`.
            -- ["ctrl-f"] = "preview-page-down",
            -- ["ctrl-b"] = "preview-page-up",
          },
        },
      },
      config = function(_, opts)
        local fzf = require("fzf-lua")
        fzf.setup(opts)

        vim.keymap.set("n", "<Leader>s", function()
          -- Add `--multiline` to support `\n`.
          fzf.grep_project({ cmd = "rg --line-number --column --multiline" })
        end, { desc = "fzf-lua: grep project (rg)" })

        vim.keymap.set("n", "<Leader>p", function()
          -- `proximity-sort` needs relative paths because we output
          -- relative paths with `fd`.
          local current_file = vim.fn.expand("%:.")
          local fd_cmd = "fd --hidden --type file --follow --exclude .git/"
          if current_file == "" then
            fzf.files({ cmd = fd_cmd })
          else
            -- Pass the file list through
            --   https://github.com/jonhoo/proximity-sort
            -- to prefer files closer to the current file.
            fzf.files({
              cmd = ("%s | proximity-sort %s"):format(fd_cmd, vim.fn.shellescape(current_file)),
              -- Let `fzf` apply fuzzy scoring, but prefer the original
              -- `proximity-sort` order when scores are equal. Without
              -- this, `fzf` may reorder matches based purely on fuzzy
              -- score, ignoring proximity entirely.
              fzf_opts = {
                ["--tiebreak"] = "index",
              },
            })
          end
        end, { desc = "fzf-lua: find file (fd + proximity-sort)" })
      end,
    },

    -- Nice status bar.
    {
      "itchyny/lightline.vim",
      lazy = false,
      config = function()
        vim.o.showmode = false -- Redundant.

        local function update_colors()
          local scheme = vim.o.background == "light" and "one" or "default"
          vim.g.lightline = vim.tbl_extend("force", vim.g.lightline or {}, { colorscheme = scheme })
          -- Palettes are cached by Vimscript autoload; reevaluate for the current background.
          vim.cmd.runtime("autoload/lightline/colorscheme/" .. scheme .. ".vim")
          vim.fn["lightline#init"]()
          vim.fn["lightline#colorscheme"]()
          vim.fn["lightline#update"]()
        end

        vim.api.nvim_create_autocmd("ColorScheme", {
          group = vim.api.nvim_create_augroup("UserLightline", { clear = true }),
          callback = update_colors,
        })
        update_colors()
      end,
    },

    -- Move faster with unique f/F indicators for each word on the line.
    {
      "jinh0/eyeliner.nvim",
      event = "VeryLazy",
      config = function()
        require("eyeliner").setup({
          -- Show highlights only after keypress.
          highlight_on_key = true,

          -- Dim all other characters if set to true (recommended!).
          dim = true,

          -- Set the maximum number of characters eyeliner.nvim will check from
          -- your current cursor position; this is useful if you are dealing with
          -- large files: See https://github.com/jinh0/eyeliner.nvim/issues/41
          max_length = 9999,

          -- Filetypes for which eyeliner should be disabled;
          -- e.g., to disable on help files:
          -- disabled_filetypes = {"help"}
          disabled_filetypes = {},

          -- Buftypes for which eyeliner should be disabled;
          -- e.g., disabled_buftypes = {"nofile"}
          disabled_buftypes = {},

          -- Add eyeliner to f/F/t/T keymaps;
          -- See section on advanced configuration for more information.
          default_keymaps = true,
        })
      end,
    },

    -- Database client.
    {
      "kndndrj/nvim-dbee",
      event = "VeryLazy",
      dependencies = {
        "MunifTanjim/nui.nvim",
        "MattiasMTS/cmp-dbee",
      },
      build = function()
        -- Install tries to automatically detect the install method.
        -- if it fails, try calling it with one of these parameters:
        --    "curl", "wget", "bitsadmin", "go"
        require("dbee").install()
      end,
      config = function()
        -- `persistence.json` is in `~/.local/state/nvim/dbee/`:
        --     require("dbee.sources").FileSource:new(vim.fn.stdpath("state") .. "/dbee/persistence.json"),
        require("dbee").setup( --[[optional config]])
      end,
    },
    {
      "MattiasMTS/cmp-dbee",
      ft = "sql", -- optional but good to have
      opts = {}, -- needed
    },

    -- Git integration (`:Gitsigns`).
    {
      "lewis6991/gitsigns.nvim",
      config = function()
        require("gitsigns").setup({
          on_attach = function(bufnr)
            local gitsigns = require("gitsigns")

            local function map(mode, l, r, opts)
              opts = opts or {}
              opts.buf = bufnr
              vim.keymap.set(mode, l, r, opts)
            end

            -- Hunks.
            map("n", "<Leader>gp", gitsigns.preview_hunk)
            map("n", "<Leader>gi", gitsigns.preview_hunk_inline)
            map("n", "<Leader>gs", gitsigns.stage_hunk)
            map("n", "<Leader>gS", gitsigns.stage_buffer)
            map("n", "<Leader>gr", gitsigns.reset_hunk)
            map("n", "<Leader>gR", gitsigns.reset_buffer)
            map("n", "<Leader>gN", function()
              gitsigns.nav_hunk("prev")
            end)
            map("n", "<Leader>gn", function()
              gitsigns.nav_hunk("next")
            end)
            map("n", "<Leader>gC", function()
              gitsigns.setqflist("all")
            end)

            -- Blame.
            map("n", "<Leader>gl", gitsigns.toggle_current_line_blame)
            map("n", "<Leader>gb", function()
              gitsigns.blame_line({ full = true })
            end)
            map("n", "<Leader>gB", gitsigns.blame)
          end,
        })
      end,
    },

    -- Indent guides.
    {
      "lukas-reineke/indent-blankline.nvim",
      lazy = false,
      main = "ibl",
      ---@module "ibl"
      ---@type ibl.config
      opts = {
        indent = { char = "│", highlight = "WhitespaceDimmed" },
        scope = { char = "│", highlight = "Whitespace", show_start = false, show_end = false },
      },
      config = function(_, opts)
        local hooks = require("ibl.hooks")
        hooks.register(hooks.type.HIGHLIGHT_SETUP, function()
          -- Custom colors (see `:highlight`).
          if vim.o.background == "light" then
            vim.api.nvim_set_hl(0, "WhitespaceDimmed", { fg = "#E2E2E2" })
          else
            vim.api.nvim_set_hl(0, "WhitespaceDimmed", { fg = "#333333" })
          end
        end)

        require("ibl").setup(opts)

        hooks.register(hooks.type.WHITESPACE, hooks.builtin.hide_first_space_indent_level)
        hooks.register(hooks.type.WHITESPACE, hooks.builtin.hide_first_tab_indent_level)
      end,
    },

    -- More subtle column rulers.
    {
      "lukas-reineke/virt-column.nvim",
      lazy = false,
      opts = {
        char = "│",
        highlight = "WhitespaceDimmed",
      },
    },

    -- JetBrains theme.
    {
      "nickkadutskyi/jb.nvim",
      lazy = false,
      priority = 1000,
      opts = {},
      config = function()
        local theme_group = vim.api.nvim_create_augroup("ThemeOverrides", { clear = true })
        vim.api.nvim_create_autocmd("ColorScheme", {
          group = theme_group,
          callback = function()
            if vim.o.background == "light" then
              -- TUI cursors ignore the foreground color, so keep the block
              -- distinct from both the light background and the dark glyph.
              vim.api.nvim_set_hl(0, "Cursor", { fg = "#000000", bg = "#A0A0A0" })
            else
              -- Make inlays less intrusive.
              vim.api.nvim_set_hl(0, "LspInlayHint", { fg = "Gray" })
            end

            -- Disable LSP semantic highlights (in favor of Treesitter).
            for _, highlight_group in ipairs(vim.fn.getcompletion("@lsp", "highlight")) do
              vim.api.nvim_set_hl(0, highlight_group, {})
            end
          end,
        })

        -- require("jb").setup({ transparent = true })
        vim.cmd("colorscheme jb")
        vim.keymap.set("n", "<Leader>T", function()
          vim.o.background = vim.o.background == "dark" and "light" or "dark"
        end, { desc = "Toggle light/dark theme" })
      end,
    },

    -- Auto-`cd` to Git root.
    {
      "notjedi/nvim-rooter.lua",
      lazy = false,
      config = function()
        require("nvim-rooter").setup()
      end,
    },

    {
      "qrichert/git-slides",
      event = "VeryLazy",
      config = function(plugin)
        vim.opt.rtp:append(plugin.dir .. "/plugins/nvim")
        require("lazy.core.loader").packadd(plugin.dir .. "/plugins/nvim")
        pcall(vim.cmd, "helptags " .. vim.fn.fnameescape(plugin.dir .. "/plugins/nvim/doc"))
      end,
    },

    -- Restore last session's open files for the current directory.
    --
    -- Commands:
    -- - `:AutoSession search`
    -- - `:AutoSession delete`
    -- - `:AutoSession deletePicker`
    -- - `:AutoSession purgeOrphaned`
    {
      "rmagatti/auto-session",
      lazy = false,
      ---enables autocomplete for opts
      ---@module "auto-session"
      ---@type AutoSession.Config
      opts = {
        -- suppressed_dirs = { "~/", "~/Projects", "~/Downloads", "/" },
        -- log_level = 'debug',
      },
      config = function(_, opts)
        vim.o.sessionoptions = "blank,buffers,curdir,folds,help,tabpages,winsize,winpos,terminal,localoptions"
        require("auto-session").setup(opts)
      end,
    },

    -- Edit your filesystem like a buffer.
    --
    -- Commands:
    --  - `:Oil`
    --  - `g?` Help.
    {
      "stevearc/oil.nvim",
      ---@module 'oil'
      ---@type oil.SetupOpts
      opts = {
        -- Skip the confirmation popup for simple operations (:help oil.skip_confirm_for_simple_edits)
        skip_confirm_for_simple_edits = true,
        -- Set to true to watch the filesystem for changes and reload oil.
        watch_for_changes = true,
        view_options = {
          -- Show files and directories that start with "."
          show_hidden = true,
        },
      },
      -- Optional dependencies
      -- dependencies = { { "echasnovski/mini.icons", opts = {} } },
      dependencies = { "nvim-tree/nvim-web-devicons" }, -- use if you prefer nvim-web-devicons
      -- Lazy loading is not recommended because it is very tricky to make it work correctly in all situations.
      lazy = false,
      config = function(_, opts)
        local oil = require("oil")
        oil.setup(opts)

        vim.keymap.set("n", "-", "<Cmd>Oil<CR>", { desc = "Open parent directory" })
        vim.keymap.set("n", "<Leader><Tab>", function()
          -- Look for the dedicated Oil side window in the current tab.
          local tab_wins = vim.api.nvim_tabpage_list_wins(0)
          for _, win in ipairs(tab_wins) do
            local buf = vim.api.nvim_win_get_buf(win)
            local ft = vim.api.nvim_get_option_value("filetype", { buf = buf })
            if ft == "oil" and vim.w[win].oil_side_window then
              if #tab_wins == 1 then
                vim.api.nvim_set_current_win(win)
                oil.close()
              else
                vim.api.nvim_win_close(win, true)
              end
              return
            end
          end

          -- Otherwise, open a vertical Oil split on the left.
          -- Adjust width as needed.
          vim.cmd("topleft vsplit | vertical resize 30")
          oil.open()
          vim.w.oil_side_window = true
        end, { desc = "Toggle Oil file explorer" })
      end,
    },

    -- Cased substitutions (`:S`) and case toggling (e.g., `crc` snake to camel).
    { "tpope/vim-abolish", event = "VeryLazy" },

    -- Repeat.vim remaps `.` in a way that plugins can tap into it.
    { "tpope/vim-repeat", event = "VeryLazy" },

    -- Make <C-a> and <C-x> work with dates, times, and more.
    { "tpope/vim-speeddating", event = "VeryLazy" },

    -- Change surrounding elements (e.g., replace `'` with `"`: `cs'"`).
    { "tpope/vim-surround", event = "VeryLazy" },

    -- Wakatime time tracking (`:WakaTime[Today]`).
    { "wakatime/vim-wakatime", lazy = false },

    -- Auto-pairing (quotes, parentheses, brackets).
    {
      "windwp/nvim-autopairs",
      event = "InsertEnter",
      config = true,
      -- use opts = {} for passing setup options
      -- this is equivalent to setup({}) function
    },

    -- Auto-pairing (HTML tags).
    {
      "windwp/nvim-ts-autotag",
      lazy = false, -- Plugin handles it well (as per the docs).
      config = function()
        require("nvim-ts-autotag").setup({
          opts = {
            enable_close = true, -- Auto close tags
            enable_rename = true, -- Auto rename pairs of tags
            enable_close_on_slash = true, -- Auto close on trailing </
          },
          per_filetype = {
            -- You can override individual settings per filetype
            -- ["html"] = { enable_close = false },
          },
        })
      end,
    },

    --- DAP ---

    -- Debug Adapter Protocol (DAP) integration.
    --
    -- Note: `nvim-dap` natively reads `.vscode/launch.json`.
    --
    -- Keymaps:
    --  - `<Leader>b`  Toggle breakpoint.
    --  - `<Leader>gc` Run to cursor.
    --  - `<Leader>?`  Evaluate variable under cursor.
    --  - `<Leader>dm` Test method (Python).
    --  - `<Leader>dc` Test class (Python).
    --  - `<F1>`       Run in Debug/Continue.
    --  - `<F2>`       Step into.
    --  - `<F3>`       Step over.
    --  - `<F4>`       Step out.
    --  - `<F5>`       Step back.
    --  - `<F13>`      Restart.
    {
      "mfussenegger/nvim-dap",
      dependencies = {
        "rcarriga/nvim-dap-ui",
        "theHamsta/nvim-dap-virtual-text",
        "nvim-neotest/nvim-nio",
        "williamboman/mason.nvim",
        "WhoIsSethDaniel/mason-tool-installer.nvim",
        "mfussenegger/nvim-dap-python",
      },
      event = "VeryLazy",
      config = function()
        local dap = require("dap")
        local ui = require("dapui")

        ui.setup()

        require("nvim-dap-virtual-text").setup({})

        require("mason-tool-installer").setup({
          ensure_installed = { "debugpy" },
        })

        local debugpy_python = vim.fn.stdpath("data") .. "/mason/packages/debugpy/venv/bin/python"
        require("dap-python").setup(debugpy_python)

        vim.keymap.set("n", "<Leader>b", dap.toggle_breakpoint)
        vim.keymap.set("n", "<Leader>gc", dap.run_to_cursor)

        -- Eval var under cursor
        vim.keymap.set("n", "<Leader>?", function()
          ui.eval(nil, { enter = true })
        end)

        vim.keymap.set("n", "<Leader>dm", function()
          require("dap-python").test_method()
        end)
        vim.keymap.set("n", "<Leader>dc", function()
          require("dap-python").test_class()
        end)

        vim.keymap.set("n", "<F1>", dap.continue)
        vim.keymap.set("n", "<F2>", dap.step_into)
        vim.keymap.set("n", "<F3>", dap.step_over)
        vim.keymap.set("n", "<F4>", dap.step_out)
        vim.keymap.set("n", "<F5>", dap.step_back)
        vim.keymap.set("n", "<F13>", dap.restart)

        dap.listeners.before.attach.dapui_config = function()
          ui.open()
        end
        dap.listeners.before.launch.dapui_config = function()
          ui.open()
        end
        dap.listeners.before.event_terminated.dapui_config = function()
          ui.close()
        end
        dap.listeners.before.event_exited.dapui_config = function()
          ui.close()
        end
      end,
    },

    --- Mason ---

    -- Mason is a package manager, like `brew` for Neovim. It doesn't
    -- install packages on its own by default.
    {
      "mason-org/mason.nvim",
      event = "VeryLazy", -- This is Mason's UI.
      opts = {},
    },

    -- For the LSPs, refer to the 'LSP' section.

    --- Treesitter ---

    {
      "nvim-treesitter/nvim-treesitter",
      branch = "main",
      lazy = false,
      build = ":TSUpdate",
      config = function()
        local treesitter = require("nvim-treesitter")
        -- If you need to change the installation directory of the parsers (see -> Advanced Setup)
        -- Default: ~/.local/share/nvim/site/parser/
        treesitter.setup({})
        -- A list of parser names, or "all" (the listed parsers MUST always be installed)
        -- NOTE: these are the names of the parsers and not the filetype.
        treesitter.install({
          "bash",
          "c",
          "caddy",
          "cpp",
          "css",
          "csv",
          "dockerfile",
          "editorconfig",
          "fish",
          "git_config",
          "git_rebase",
          "gitattributes",
          "gitcommit",
          "gitignore",
          "html",
          "javadoc",
          "javascript",
          "json",
          -- "latex", -- Requires Treesitter CLI.
          "lua",
          "luadoc",
          "make",
          "markdown",
          "markdown_inline",
          "mermaid",
          "nginx",
          "po",
          "python",
          "query",
          "regex",
          "rust",
          "sql",
          "ssh_config",
          "terraform",
          "toml",
          "tsx",
          "typescript",
          "vim",
          "vimdoc",
          "xml",
          "yaml",
        })

        -- Do not use virtual text to highlight the end of a block.
        vim.g.matchup_treesitter_disable_virtual_text = true
        vim.api.nvim_create_autocmd("FileType", {
          group = vim.api.nvim_create_augroup("UserTreesitter", { clear = true }),
          callback = function(ev)
            -- Disable slow treesitter highlight for large files.
            local stats = vim.uv.fs_stat(vim.api.nvim_buf_get_name(ev.buf))
            if stats and stats.size > 512 * 1024 then
              vim.schedule(function()
                vim.notify("Treesitter disabled for large file: " .. stats.size .. " bytes", vim.log.levels.WARN)
              end)
              return
            end

            local lang = vim.treesitter.language.get_lang(vim.bo[ev.buf].filetype)
            if lang and vim.treesitter.language.add(lang) then
              -- Using `:h syntax` and tree-sitter at the same time may slow down your editor,
              -- and you may see some duplicate highlights.
              vim.treesitter.start(ev.buf, lang)
            end
          end,
        })
      end,
    },

    {
      "nvim-treesitter/nvim-treesitter-textobjects",
      branch = "main",
      lazy = false,
      dependencies = { "nvim-treesitter/nvim-treesitter" },
      config = function()
        require("nvim-treesitter-textobjects").setup({
          select = {
            -- Automatically jump forward to textobj, similar to targets.vim
            lookahead = true,

            -- You can choose the select mode (default is charwise 'v')
            --
            -- Can also be a function which gets passed a table with the keys
            -- * query_string: eg '@function.inner'
            -- * method: eg 'v' or 'o'
            -- and should return the mode ('v', 'V', or '<c-v>') or a table
            -- mapping query_strings to modes.
            -- selection_modes = {
            --   ['@parameter.outer'] = 'v', -- charwise
            --   ['@function.outer'] = 'V', -- linewise
            --   ['@class.outer'] = '<c-v>', -- blockwise
            -- },
            -- If you set this to `true` (default is `false`) then any textobject is
            -- extended to include preceding or succeeding whitespace. Succeeding
            -- whitespace has priority in order to act similarly to eg the built-in
            -- `ap`.
            --
            -- Can also be a function which gets passed a table with the keys
            -- * query_string: eg '@function.inner'
            -- * selection_mode: eg 'v'
            -- and should return true or false
            include_surrounding_whitespace = false,
          },
        })

        local select = require("nvim-treesitter-textobjects.select")
        -- You can use the capture groups defined in textobjects.scm
        -- `af` selects the whole function; `if` selects its inner part.
        vim.keymap.set({ "x", "o" }, "af", function()
          select.select_textobject("@function.outer", "textobjects")
        end)
        vim.keymap.set({ "x", "o" }, "if", function()
          select.select_textobject("@function.inner", "textobjects")
        end)
        -- `ac` selects the whole class; `ic` selects its inner part.
        vim.keymap.set({ "x", "o" }, "ac", function()
          select.select_textobject("@class.outer", "textobjects")
        end)
        vim.keymap.set({ "x", "o" }, "ic", function()
          select.select_textobject("@class.inner", "textobjects")
        end)
        -- You can optionally set descriptions to the mappings (used in the desc parameter of
        -- nvim_buf_set_keymap) which plugins like which-key display
        -- You can also use captures from other query groups like `locals.scm`
        -- `as` selects a language scope.
        vim.keymap.set({ "x", "o" }, "as", function()
          select.select_textobject("@local.scope", "locals")
        end, { desc = "Select language scope" })
      end,
    },

    --- LSP, Completions, et al. ---

    -- Mason will not install dependencies by default. This installs
    -- language servers automatically.
    {
      "mason-org/mason-lspconfig.nvim",
      event = "VeryLazy", -- Not part of initial rendering.
      opts = {
        -- For configuration, see `vim.lsp.config("...")`.
        ensure_installed = {
          "ansiblels",
          "bashls",
          "biome",
          "docker_language_server",
          "fish_lsp",
          "gh_actions_ls",
          -- TODO: See: https://github.com/LaBatata101/sith-language-server
          "jedi_language_server",
          "just",
          "lua_ls",
          "postgres_lsp",
          "ruff",
          "rust_analyzer",
          "tailwindcss",
          "terraformls",
          "tsc",
          -- Better than pyright, but jedi still wins with Django.
          -- Having both enabled is a pain, duplicated info and makes
          -- go-to-definition annoying by opening quickfix with
          -- duplicated paths.
          -- "ty",
          "yamlls",
        },
        -- Enable all Mason-installed servers, not only `ensure_installed`.
        -- Keep this enabled: there are no separate `vim.lsp.enable()` calls.
        automatic_enable = true,
      },
      dependencies = {
        { "mason-org/mason.nvim", opts = {} },
        "neovim/nvim-lspconfig",
      },
    },

    -- Supplies the server configurations used by Mason's automatic activation.
    { "neovim/nvim-lspconfig", event = "BufReadPre" },

    -- Auto-completion, inlay hints and method signatures.
    {
      "saghen/blink.cmp",

      dependencies = { "saghen/blink.compat" },

      -- use a release tag to download pre-built binaries
      version = "1.*",

      ---@module "blink.cmp"
      ---@type blink.cmp.Config
      opts = {
        -- "default" (recommended) for mappings similar to built-in completions (C-y to accept)
        -- "super-tab" for mappings similar to vscode (tab to accept)
        -- "enter" for enter to accept
        -- "none" for no mappings
        --
        -- All presets have the following mappings (vim.keymap.set):
        -- C-space: Open menu or open docs if already open (`C-w` for us)
        -- C-n/C-p or Up/Down: Select next/previous item
        -- C-f/C-b: Scroll documentation down/up.
        -- C-e: Hide menu
        -- C-k: Toggle signature help (if signature.enabled = true)
        --
        -- See :h blink-cmp-config-keymap for defining your own keymap
        keymap = {
          preset = "default",
          -- With `Enter` to accept completions you can't add a
          -- line-break without accepting a completion.
          -- ["<CR>"] = { "accept", "fallback" },
          ["<Tab>"] = { "accept", "fallback" },
          ["<C-w>"] = { "show", "show_documentation", "hide_documentation", "fallback" }, -- Remap `<C-Space>`, taken by macOS.
        },

        appearance = {
          -- "mono" (default) for "Nerd Font Mono" or "normal" for "Nerd Font"
          -- Adjusts spacing to ensure icons are aligned
          nerd_font_variant = "mono",
        },

        completion = {
          -- (Default) Only show the documentation popup when manually triggered
          documentation = { auto_show = false },
          -- Greyed-out preview of the completion.
          ghost_text = { enabled = true },
        },

        -- Default list of enabled providers defined so that you can extend it
        -- elsewhere in your config, without redefining it, due to `opts_extend`
        sources = {
          default = { "lsp", "path", "snippets", "buffer" },

          -- For Dbee, see https://github.com/MattiasMTS/cmp-dbee/issues/29
          per_filetype = {
            -- Dbee
            sql = { "dbee", inherit_defaults = true },
          },
          providers = {
            dbee = { name = "cmp-dbee", module = "blink.compat.source" },
          },
        },

        -- (Default) Rust fuzzy matcher for typo resistance and significantly better performance
        -- You may use a lua implementation instead by using `implementation = "lua"` or fallback to the lua implementation,
        -- when the Rust fuzzy matcher is not available, by using `implementation = "prefer_rust"`
        --
        -- See the fuzzy documentation for more information
        fuzzy = { implementation = "prefer_rust_with_warning" },
      },
      opts_extend = { "sources.default" },
    },
    -- Compatibility with `nvim-cmp` plugins.
    {
      "saghen/blink.compat",
      -- use v2.* for blink.cmp v1.*
      version = "2.*",
      -- lazy.nvim will automatically load the plugin when it's required by blink.cmp
      lazy = true,
      -- make sure to set opts so that lazy.nvim calls blink.compat's setup
      opts = {},
    },

    -- Rust.
    --
    -- Features:
    --  - Auto-integration with the Cargo syntax checker.
    --
    -- Commands:
    --  - `:RustTest` Run test under cursor.
    {
      "rust-lang/rust.vim",
      ft = { "rust" },
      config = function()
        -- Explicitly disable format-on-save.
        vim.g.rustfmt_autosave = 0
      end,
    },
  },
  -- Configure any other settings here. See the documentation for more details.
  -- colorscheme that will be used when installing plugins.
  install = { colorscheme = { "jb", "default" } },
  checker = {
    -- automatically check for plugin updates
    enabled = true,
    -- decrease the frequency of update-checking to once a month
    frequency = 3600 * 24 * 30,
  },
})

--- LSP ---

-- Configure language servers.

-- Those LSPs are installed via Mason. We use the `mason-lspconfig`
-- plugin to install and enable them automatically.

-- Lua + Neovim API integration.
vim.lsp.config("lua_ls", {
  on_init = function(client)
    if client.workspace_folders then
      local path = client.workspace_folders[1].name
      if
        path ~= vim.fn.stdpath("config")
        and (vim.uv.fs_stat(path .. "/.luarc.json") or vim.uv.fs_stat(path .. "/.luarc.jsonc"))
      then
        return
      end
    end

    client.config.settings.Lua = vim.tbl_deep_extend("force", client.config.settings.Lua, {
      runtime = {
        -- Tell the language server which version of Lua you're using (most
        -- likely LuaJIT in the case of Neovim)
        version = "LuaJIT",
        -- Tell the language server how to find Lua modules same way as Neovim
        -- (see `:h lua-module-load`)
        path = {
          "lua/?.lua",
          "lua/?/init.lua",
        },
      },
      -- Make the server aware of Neovim runtime files
      workspace = {
        checkThirdParty = false,
        library = {
          vim.env.VIMRUNTIME,
          -- Depending on the usage, you might want to add additional paths
          -- here.
          -- '${3rd}/luv/library'
          -- '${3rd}/busted/library'
        },
        -- Or pull in all of 'runtimepath'.
        -- Note: this is a lot slower and will cause issues when working on
        -- your own configuration.
        -- See https://github.com/neovim/nvim-lspconfig/issues/3189
        -- library = {
        --   vim.api.nvim_get_runtime_file('', true),
        -- }
      },
    })
  end,
  settings = {
    Lua = {},
  },
})

vim.lsp.config("yamlls", {
  settings = {
    yaml = {
      schemas = {
        -- Keep the patterns separate. In `yaml-language-server` 2.0.0,
        -- schema lookup expands braces and lets `/**/` match zero
        -- directories. The Kubernetes parser treats braces literally
        -- and requires at least one directory for `/**/`.
        kubernetes = {
          "**/.k8s/*.yml",
          "**/.k8s/*.yaml",
          "**/.k8s/**/*.yml",
          "**/.k8s/**/*.yaml",
          "**/k8s/*.yml",
          "**/k8s/*.yaml",
          "**/k8s/**/*.yml",
          "**/k8s/**/*.yaml",
        },
      },
    },
  },
})

vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("UserLspConfig", {}),
  callback = function(ev)
    -- Buffer local mappings.
    local opts = { buf = ev.buf }

    vim.keymap.set("n", "<Leader>d", function()
      vim.diagnostic.open_float()
    end, opts)

    -- These GLOBAL keymaps are created unconditionally when Nvim starts:
    -- - "grn" is mapped in Normal mode to `vim.lsp.buf.rename()`
    -- - "gra" is mapped in Normal and Visual mode to `vim.lsp.buf.code_action()`
    -- - "grr" is mapped in Normal mode to `vim.lsp.buf.references()`
    -- - "gri" is mapped in Normal mode to `vim.lsp.buf.implementation()`
    -- - "grt" is mapped in Normal mode to `vim.lsp.buf.type_definition()`
    -- - "gO" is mapped in Normal mode to `vim.lsp.buf.document_symbol()`
    -- - CTRL-S is mapped in Insert mode to `vim.lsp.buf.signature_help()`

    vim.keymap.set("n", "gD", vim.lsp.buf.declaration, opts)
    vim.keymap.set("n", "gd", vim.lsp.buf.definition, opts)
    vim.keymap.set("n", "K", vim.lsp.buf.hover, opts)
    vim.keymap.set("n", "<Leader>f", function()
      vim.lsp.buf.format({ async = true })
    end, opts)

    -- Inlay hints default to off; preserve the user's choice across client attachments.
    vim.keymap.set("n", "<Leader>h", function()
      local filter = { bufnr = ev.buf }
      vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled(filter), filter)
    end, opts)
  end,
})
