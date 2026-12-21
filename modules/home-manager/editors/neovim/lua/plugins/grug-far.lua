return {
    "grug-far.nvim",
    cmd = { "GrugFar", "GrugFarWithin" },
    keys = {
        {
            "<leader>sr",
            function()
                require("grug-far").open()
            end,
            mode = { "n", "x" },
            desc = "Search and Replace",
        },
    },
    after = function()
        require("grug-far").setup()
    end,
}
