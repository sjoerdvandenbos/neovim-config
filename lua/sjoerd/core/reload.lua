-- Lua caches modules in package.loaded, so :source $MYVIMRC is a no-op for
-- anything under sjoerd.core. Dropping the cache entry forces a re-run.
-- sjoerd.lazy is deliberately absent: re-running the plugin manager mid-session
-- is not something this should attempt. Restart for plugin changes.
local modules = {
    "sjoerd.core.set",
    "sjoerd.core.remap",
    "sjoerd.core.autocmd",
}

vim.api.nvim_create_user_command("Reload", function()
    for _, module in ipairs(modules) do
        package.loaded[module] = nil
        local ok, err = pcall(require, module)
        if not ok then
            vim.notify(("Reload failed in %s\n%s"):format(module, err), vim.log.levels.ERROR)
            return
        end
    end

    -- Highlight overrides live in a ColorScheme autocmd, which only fires when
    -- a colorscheme is applied. Re-apply the current one to trigger them.
    if vim.g.colors_name then
        vim.cmd.colorscheme(vim.g.colors_name)
    end

    vim.notify("config reloaded", vim.log.levels.INFO)
end, { desc = "Re-run core config modules and re-apply the colorscheme" })
