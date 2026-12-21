return {
    "todo-comments.nvim",
    event = { "BufReadPost", "BufNewFile" },
    after = function()
        require("todo-comments").setup()
    end,
}
