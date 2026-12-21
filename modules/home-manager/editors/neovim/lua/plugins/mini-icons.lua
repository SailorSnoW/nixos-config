return {
    {
        "mini.icons",
        after = function()
            local MiniIcons = require("mini.icons")
            MiniIcons.setup()
            MiniIcons.mock_nvim_web_devicons()
        end,
    },
}
