-- Set <space> as the leader key
-- See `:help mapleader`
--  NOTE: Must happen before plugins are loaded (otherwise wrong leader will be used)
vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

-- Disable Netrw as we use another explorer
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

-- [[ Options ]]
vim.opt.number = true
vim.opt.relativenumber = true

vim.opt.mouse = "a"

-- Don't show the mode, since it's already in the status line
vim.opt.showmode = false

-- Sync clipboard between OS and Neovim.
--  Scheduled after `UiEnter` because it can increase startup time.
vim.schedule(function()
    vim.opt.clipboard = "unnamedplus"
end)

vim.opt.breakindent = true

-- Save undo history
vim.opt.undofile = true

-- Case-insensitive searching UNLESS \C or one or more capital letters in the search term
vim.opt.ignorecase = true
vim.opt.smartcase = true

-- Keep signcolumn on by default
vim.opt.signcolumn = "yes"

vim.opt.updatetime = 250
vim.opt.swapfile = false

-- Shorter mapped sequence wait time, so the which-key popup shows sooner
vim.opt.timeoutlen = 150

vim.opt.splitright = true
vim.opt.splitbelow = true

-- Whitespace characters to display
vim.opt.list = true
vim.opt.listchars = { tab = "» ", trail = "·", nbsp = "␣" }

-- Preview substitutions live, as you type!
vim.opt.inccommand = "split"

vim.opt.cursorline = true

-- Minimal number of screen lines to keep above and below the cursor.
vim.opt.scrolloff = 7

vim.diagnostic.config({
    virtual_text = {
        severity = {
            max = vim.diagnostic.severity.WARN,
        },
    },
    virtual_lines = {
        severity = {
            min = vim.diagnostic.severity.ERROR,
        },
    },
    update_in_insert = false,
})

-- [[ Autocommands ]]
vim.api.nvim_create_autocmd("TextYankPost", {
    desc = "Highlight when yanking (copying) text",
    group = vim.api.nvim_create_augroup("highlight-yank", { clear = true }),
    callback = function()
        vim.hl.on_yank()
    end,
})

-- [[ Keymaps ]]
local keymap = vim.keymap

-- Clear search highlights
keymap.set("n", "<Esc>", "<cmd>nohlsearch<CR>")

keymap.set("n", "<leader>bd", "<cmd>bdelete<cr>", { desc = "Delete Buffer" })
keymap.set("n", "<leader>bo", "<cmd>%bdelete|edit#<cr>", { desc = "Delete Other Buffers" })

keymap.set("n", "<leader>q", vim.diagnostic.setloclist, { desc = "Open diagnostic [Q]uickfix list" })

-- Split navigation with CTRL+<hjkl>
keymap.set("n", "<C-h>", "<C-w><C-h>", { desc = "Move focus to the left window" })
keymap.set("n", "<C-l>", "<C-w><C-l>", { desc = "Move focus to the right window" })
keymap.set("n", "<C-j>", "<C-w><C-j>", { desc = "Move focus to the lower window" })
keymap.set("n", "<C-k>", "<C-w><C-k>", { desc = "Move focus to the upper window" })

keymap.set({ "n", "x" }, "<leader>ca", vim.lsp.buf.code_action, { desc = "Code Actions" })
keymap.set("n", "<leader>rn", vim.lsp.buf.rename, { desc = "Rename Symbol" })
keymap.set({ "n", "x" }, "<leader>cf", function()
    vim.lsp.buf.format({ async = true })
end, { desc = "Format Document" })

-- [[ LSP ]]
-- Server configs come from nvim-lspconfig. Binaries are bundled through `extraBinPath`, except
-- elixirls, svelte, clangd (project dev shells) and sourcekit (Xcode/Swift toolchain).

-- sourcekit also attaches to c/cpp buffers by default; leave those to clangd, which reads
-- the project's compile_commands.json.
vim.lsp.config("sourcekit", {
    filetypes = { "swift", "objc", "objcpp" },
})

-- Vue support in vtsls through the plugin shipped with vue-language-server
local vue_language_server_path = vim.fs.dirname(vim.fn.resolve(vim.fn.exepath("vue-language-server")))
    .. "/../lib/language-tools/packages/language-server/node_modules/@vue/typescript-plugin"
local vue_plugin = {
    name = "@vue/typescript-plugin",
    location = vue_language_server_path,
    languages = { "vue" },
    configNamespace = "typescript",
    enableForWorkspaceTypeScriptVersions = true,
}

vim.lsp.config("vtsls", {
    settings = {
        vtsls = {
            tsserver = {
                globalPlugins = {
                    vue_plugin,
                },
            },
        },
    },
    filetypes = { "typescript", "javascript", "javascriptreact", "typescriptreact", "vue" },
})

vim.lsp.enable({
    "clangd",
    "elixirls",
    "jsonls",
    "lua_ls",
    "marksman",
    "nixd",
    "sourcekit",
    "svelte",
    "terraformls",
    "vtsls",
    "vue_ls",
    "yamlls",
})
