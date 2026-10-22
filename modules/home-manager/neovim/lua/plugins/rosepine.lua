return {
    "rose-pine",
    priority = 1000,
    after = function()
        require("rose-pine").setup({
            dark_variant = "moon",
            styles = {
                transparency = true,
            },
        })

        vim.cmd.colorscheme("rose-pine")
    end,
}
