local in_cwd = { filter = { cwd = true } }

-- Defer `Snacks` lookups until the mapping is pressed
local function pick(source, opts)
    return function()
        Snacks.picker[source](opts)
    end
end

local function explore(opts)
    return function()
        Snacks.explorer.open(opts)
    end
end

return {
    "snacks.nvim",
    priority = 1000,
    lazy = false,
    keys = {
        { "<leader>,", pick("buffers"), desc = "Buffers" },
        { "<leader>/", pick("grep", in_cwd), desc = "Grep (Cwd)" },
        { "<leader>:", pick("command_history"), desc = "Command History" },
        { "<leader><space>", pick("files", in_cwd), desc = "Find Files" },

        -- find
        { "<leader>fb", pick("buffers"), desc = "Buffers" },
        { "<leader>ff", pick("files", in_cwd), desc = "Find Files" },
        { "<leader>fF", pick("files"), desc = "Find Files (Root Dir)" },
        { "<leader>fg", pick("git_files"), desc = "Find Git Files" },
        { "<leader>fr", pick("recent"), desc = "Recent" },

        -- Grep
        { "<leader>sb", pick("lines"), desc = "Buffer Lines" },
        { "<leader>sB", pick("grep_buffers"), desc = "Grep Open Buffers" },
        { "<leader>sg", pick("grep", in_cwd), desc = "Grep" },
        { "<leader>sG", pick("grep"), desc = "Grep (Root Dir)" },
        { "<leader>sw", pick("grep_word"), desc = "Visual selection or word", mode = { "n", "x" } },

        -- search
        { '<leader>s"', pick("registers"), desc = "Registers" },
        { "<leader>sa", pick("autocmds"), desc = "Autocmds" },
        { "<leader>sc", pick("command_history"), desc = "Command History" },
        { "<leader>sC", pick("commands"), desc = "Commands" },
        { "<leader>sd", pick("diagnostics"), desc = "Diagnostics" },
        { "<leader>sh", pick("help"), desc = "Help Pages" },
        { "<leader>sH", pick("highlights"), desc = "Highlights" },
        { "<leader>sj", pick("jumps"), desc = "Jumps" },
        { "<leader>sk", pick("keymaps"), desc = "Keymaps" },
        { "<leader>sl", pick("loclist"), desc = "Location List" },
        { "<leader>sM", pick("man"), desc = "Man Pages" },
        { "<leader>sm", pick("marks"), desc = "Marks" },
        { "<leader>sR", pick("resume"), desc = "Resume" },
        { "<leader>sq", pick("qflist"), desc = "Quickfix List" },
        { "<leader>uC", pick("colorschemes"), desc = "Colorschemes" },
        { "<leader>qp", pick("projects"), desc = "Projects" },

        -- LSP
        { "gd", pick("lsp_definitions"), desc = "Goto Definition" },
        { "gr", pick("lsp_references"), desc = "References", nowait = true },
        { "gI", pick("lsp_implementations"), desc = "Goto Implementation" },
        { "gy", pick("lsp_type_definitions"), desc = "Goto T[y]pe Definition" },
        { "<leader>ss", pick("lsp_symbols"), desc = "LSP Symbols" },
        { "<leader>sS", pick("lsp_workspace_symbols"), desc = "LSP Workspace Symbols" },

        -- Explorer
        { "<leader>e", explore(in_cwd), desc = "Toggle Explorer (Cwd)" },
        { "<leader>E", explore(), desc = "Toggle Explorer (Root Dir)" },
    },
    after = function()
        require("snacks").setup({
            bigfile = { enabled = true },
            dashboard = { enabled = false },
            explorer = { enabled = true },
            indent = { enabled = true },
            input = { enabled = true },
            image = { enabled = true },
            picker = { enabled = true },
            notifier = { enabled = true },
            quickfile = { enabled = true },
            scope = { enabled = true },
            scroll = { enabled = true },
            statuscolumn = { enabled = true },
            words = { enabled = true },
        })
    end,
}
