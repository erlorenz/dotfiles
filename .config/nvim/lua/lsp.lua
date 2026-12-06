-- LSP + completion. Servers are native (vim.lsp.enable), completion is
-- blink.cmp — no Mason, no nvim-cmp.
--
-- Servers are plain binaries installed by GLOBAL MISE (~/.config/mise/
-- config.toml), so the same binaries serve nvim, Claude Code, and anything
-- else on every machine. nvim-lspconfig (loaded in plugins.lua) only
-- provides the per-server config data; vim.lsp.enable() does the rest:
-- it starts the right server when a matching filetype opens.

-- === Completion (blink.cmp) ===============================================

require("blink.cmp").setup({
  keymap = {
    -- "enter" preset: Enter accepts the selected item, plain Enter is a
    -- newline when nothing is selected — the VS Code feel. C-e dismisses.
    -- <C-Space> (from the preset) summons the menu / toggles docs: the
    -- hammer key lives on.
    preset = "enter",
    -- Tab/S-Tab walk the menu (and jump snippet placeholders when inside one)
    ["<Tab>"] = { "select_next", "snippet_forward", "fallback" },
    ["<S-Tab>"] = { "select_prev", "snippet_backward", "fallback" },
  },
  completion = {
    documentation = { auto_show = true }, -- docs panel beside the menu, like VS Code
  },
  signature = { enabled = true }, -- param hints popup while typing a call
})

-- Advertise blink's extra client capabilities to every server
-- (must run before vim.lsp.enable below)
vim.lsp.config("*", { capabilities = require("blink.cmp").get_lsp_capabilities() })

-- === Servers ==============================================================

-- Tweak a server before enabling it with vim.lsp.config(name, {...}).
-- lua_ls needs to know it's running inside nvim, or it flags `vim` as
-- an undefined global in this very config.
vim.lsp.config("lua_ls", {
  settings = {
    Lua = {
      runtime = { version = "LuaJIT" },
      workspace = { library = { vim.env.VIMRUNTIME } },
    },
  },
})

vim.lsp.enable({
  "gopls",        -- Go         (mise: gopls)
  "ts_ls",        -- TS/JS      (mise: npm:typescript-language-server)
  "lua_ls",       -- Lua        (mise: lua-language-server)
  "basedpyright", -- Python     (mise: npm:basedpyright)
  "taplo",        -- TOML       (mise: taplo) — schema checks for mise config
})

-- Diagnostics: short text at the end of other lines with a problem, and the
-- full message expanded under the line the cursor is on (never both).
vim.diagnostic.config({
  virtual_text = { current_line = false },
  virtual_lines = { current_line = true },
  severity_sort = true,
})

-- === Per-buffer LSP behavior ==============================================

vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(ev)
    local client = assert(vim.lsp.get_client_by_id(ev.data.client_id))

    -- Built-in `gd` only searches the current file; use LSP when attached
    vim.keymap.set("n", "gd", function() Snacks.picker.lsp_definitions() end, {
      buffer = ev.buf,
      desc = "Go to definition",
    })

    -- Format-on-save for Go only: gofmt is the same everywhere. Other
    -- servers' formatters (ts_ls, lua_ls, taplo) would fight the project's
    -- own formatter (prettier, biome...) and add noise to agents' diffs.
    -- Format by hand with :lua vim.lsp.buf.format() when wanted.
    if client.name == "gopls" and client:supports_method("textDocument/formatting") then
      vim.api.nvim_create_autocmd("BufWritePre", {
        buffer = ev.buf,
        callback = function()
          vim.lsp.buf.format({ bufnr = ev.buf, id = client.id, timeout_ms = 1000 })
        end,
      })
    end
  end,
})
