-- Plugins via vim.pack — Neovim 0.12's built-in plugin manager.
--
-- Philosophy: native first. Neovim 0.12 already does LSP, snippets,
-- commenting (gc), undotree (:Undotree), diffing (:DiffTool) and a new
-- message/cmdline UI (ui2, options.lua). Plugins only fill real gaps:
--
--   tokyonight      colorscheme (matches the terminal theme)
--   nvim-treesitter parser installer (highlighting itself is native)
--   nvim-lspconfig  server config data for vim.lsp.enable (lsp.lua)
--   blink.cmp       completion (lsp.lua)
--   mini.nvim       small editing/UI modules — one repo, pick modules below
--   snacks.nvim     picker, lazygit — the bigger UI pieces
--
-- How vim.pack works:
--   * vim.pack.add() clones anything missing into
--     ~/.local/share/nvim/site/pack/core/opt/ and loads it.
--   * Exact versions live in ~/.config/nvim/nvim-pack-lock.json (synced).
--   * Update: :lua vim.pack.update()   (review buffer opens; :write applies)
--   * Remove: delete the line, then :lua vim.pack.del({ "name" })

-- nvim-treesitter compiles parsers; recompile them after it updates.
-- Hooks must be registered BEFORE the vim.pack.add() call that triggers them.
vim.api.nvim_create_autocmd("PackChanged", {
  callback = function(ev)
    if ev.data.spec.name == "nvim-treesitter" and ev.data.kind == "update" then
      vim.schedule(function() vim.cmd("TSUpdate") end)
    end
  end,
})

vim.pack.add({
  "https://github.com/folke/tokyonight.nvim",
  { src = "https://github.com/nvim-treesitter/nvim-treesitter", version = "main" },
  "https://github.com/neovim/nvim-lspconfig",
  -- tagged releases ship a prebuilt Rust fuzzy matcher (no cargo needed)
  { src = "https://github.com/saghen/blink.cmp", version = vim.version.range("1.*") },
  "https://github.com/nvim-mini/mini.nvim",
  "https://github.com/folke/snacks.nvim",
}, {
  -- no prompt: the list is version-controlled, and a prompt would hang the
  -- headless first boot on a new machine
  confirm = false,
})

local map = vim.keymap.set

-- === Colorscheme ==========================================================

vim.cmd.colorscheme("tokyonight-night")

-- === Treesitter ===========================================================

-- nvim ships c, lua, vim, vimdoc, query, markdown parsers; install the rest.
local ts_install = require("nvim-treesitter").install({
  "go", "gomod", "gosum",
  "javascript", "typescript", "tsx", "jsdoc",
  "python", "ruby",
  "json", "yaml", "toml",
  "html", "css",
  "bash", "dockerfile", "sql",
  "markdown_inline", "gitcommit", "diff",
})
-- Headless first boot (mise bootstrap): wait so parsers aren't killed mid-build.
if ts_install and #vim.api.nvim_list_uis() == 0 then
  ts_install:wait(300000)
end

-- Native treesitter highlighting + treesitter indent wherever a parser exists.
vim.api.nvim_create_autocmd("FileType", {
  callback = function(ev)
    if vim.treesitter.language.get_lang(ev.match) and pcall(vim.treesitter.start, ev.buf) then
      vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
    end
  end,
})

-- === mini.nvim ============================================================

-- Icons first: snacks and the statusline pick them up.
require("mini.icons").setup()
MiniIcons.mock_nvim_web_devicons()

require("mini.statusline").setup() -- mode, git, diagnostics, file, position
require("mini.pairs").setup()      -- auto-close brackets and quotes
require("mini.surround").setup()   -- sa/sd/sr: add/delete/replace surroundings
require("mini.ai").setup()         -- better a/i textobjects: va), ciq, dif...

-- Git hunks in the gutter. ]h [h jump, gh stages (apply), gH resets.
require("mini.diff").setup()
map("n", "<leader>go", function() MiniDiff.toggle_overlay() end, { desc = "Toggle diff overlay" })

-- Editable file browser: "-" opens the current file's directory.
-- Edit the listing like text (rename/delete/create lines), "=" applies.
require("mini.files").setup({ windows = { preview = true } })
map("n", "-", function() MiniFiles.open(vim.api.nvim_buf_get_name(0)) end, { desc = "Files (current dir)" })
map("n", "<leader>e", function() MiniFiles.open() end, { desc = "Files (project root)" })

-- Key hints: press <Space>, g, [, ], z, <C-w>... and pause to see options.
local clue = require("mini.clue")
clue.setup({
  window = { delay = 400 },
  triggers = {
    { mode = "n", keys = "<Leader>" }, { mode = "x", keys = "<Leader>" },
    { mode = "n", keys = "g" },        { mode = "x", keys = "g" },
    { mode = "n", keys = "[" },        { mode = "n", keys = "]" },
    { mode = "n", keys = "z" },        { mode = "x", keys = "z" },
    { mode = "n", keys = "<C-w>" },
    { mode = "n", keys = "'" },        { mode = "n", keys = "`" },
    { mode = "n", keys = '"' },        { mode = "x", keys = '"' },
    { mode = "i", keys = "<C-r>" },    { mode = "c", keys = "<C-r>" },
  },
  clues = {
    { mode = "n", keys = "<Leader>g", desc = "+git" },
    { mode = "n", keys = "<Leader>s", desc = "+search" },
    clue.gen_clues.builtin_completion(),
    clue.gen_clues.g(),
    clue.gen_clues.marks(),
    clue.gen_clues.registers(),
    clue.gen_clues.windows(),
    clue.gen_clues.z(),
  },
})

-- === snacks.nvim ==========================================================

-- Only the modules listed here are active; everything else stays off.
require("snacks").setup({
  picker = {
    enabled = true,              -- fuzzy finder (files, grep, LSP, ...)
    -- Show dotfiles (.config, .github, .claude); .gitignore is still respected.
    -- Also avoids needing Snacks' Alt+h toggle (which Herdr uses for pane left).
    sources = {
      files = { hidden = true },
      grep = { hidden = true },
    },
  },
  lazygit = { enabled = true },  -- lazygit in a float, themed to match
  indent = { enabled = true },   -- indent guides + current scope
  bigfile = { enabled = true },  -- huge files skip treesitter/LSP
  input = { enabled = true },    -- nicer vim.ui.input (LSP rename etc.)
})

-- Muscle memory from VS Code in the comments.
map("n", "<leader>f", function() Snacks.picker.files() end, { desc = "Find files" })         -- Cmd+P
map("n", "<leader>/", function() Snacks.picker.grep() end, { desc = "Grep project" })        -- Cmd+Shift+F
map("n", "<leader>b", function() Snacks.picker.buffers() end, { desc = "Buffers" })
map("n", "<leader>r", function() Snacks.picker.resume() end, { desc = "Resume last picker" })
map("n", "<leader>sh", function() Snacks.picker.help() end, { desc = "Help" })
map("n", "<leader>sk", function() Snacks.picker.keymaps() end, { desc = "Keymaps" })
map("n", "<leader>sd", function() Snacks.picker.diagnostics() end, { desc = "Diagnostics" }) -- Problems panel
map("n", "<leader>ss", function() Snacks.picker.lsp_symbols() end, { desc = "Symbols (file)" })
map("n", "<leader>sS", function() Snacks.picker.lsp_workspace_symbols() end, { desc = "Symbols (workspace)" })
map({ "n", "x" }, "<leader>sw", function() Snacks.picker.grep_word() end, { desc = "Grep word/selection" })

map("n", "<leader>gg", function() Snacks.lazygit() end, { desc = "Lazygit" })
-- Reviewing agent work: changed files, then every changed hunk
map("n", "<leader>gs", function() Snacks.picker.git_status() end, { desc = "Changed files" })
map("n", "<leader>gd", function() Snacks.picker.git_diff() end, { desc = "Changed hunks" })
map("n", "<leader>gl", function() Snacks.picker.git_log_file() end, { desc = "File history" })
map("n", "<leader>gb", function() Snacks.git.blame_line() end, { desc = "Blame line" })
map({ "n", "x" }, "<leader>gB", function() Snacks.gitbrowse() end, { desc = "Open on GitHub" })
