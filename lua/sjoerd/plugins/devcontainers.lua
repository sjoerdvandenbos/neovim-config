-- Devcontainer support: Neovim keeps running on the host with the full config
-- and system tooling, only the language server is started inside the container
-- (via `devcontainer exec`). All LSP traffic is intercepted and the URIs are
-- rewritten between container and host paths.
--
-- Needs the devcontainer CLI on $PATH: npm i -g @devcontainers/cli
--
-- Rootless Docker note: container uid 0 maps to your host uid, while container
-- uid 1000 maps into the subuid range, so an image with a non-root `remoteUser`
-- cannot write to the bind-mounted workspace. Add to .devcontainer.json:
--     "remoteUser": "root", "containerUser": "root", "updateRemoteUserUID": false
--
-- Both helpers below are lazy and get pulled in by devcontainers.nvim itself
-- (it does `require('overseer')` / `require('netman')` on demand), so neither
-- costs anything in projects without a .devcontainer/.
return {
    {
        "jedrzejboczar/devcontainers.nvim",
        cmd = { "DevcontainersUp", "DevcontainersExec" },
        keys = {
            { "<leader>rc", "<cmd>DevcontainersUp<cr>",   desc = "Devcontainer: start container" },
            { "<leader>re", ":DevcontainersExec ",        desc = "Devcontainer: exec command" },
            -- Long-running or interactive commands (cargo run, gst-launch-1.0)
            -- go through overseer instead, so the output lands in a buffer you
            -- can reopen, stop and restart.
            { "<leader>rr", ":OverseerShell devcontainer exec --workspace-folder . ",
                                                          desc = "Devcontainer: run task in container" },
        },
        opts = {
            log = { level = "warn" },
        },
    },

    -- Runs `devcontainer up` as a task, so the slow first build shows live
    -- output (:OverseerToggle) instead of blocking silently.
    {
        "stevearc/overseer.nvim",
        cmd = { "OverseerToggle", "OverseerRun", "OverseerShell" },
        keys = {
            { "<leader>ro", "<cmd>OverseerToggle<cr>", desc = "Overseer: toggle task list" },
        },
        opts = {},
    },

    -- Handles docker:// buffers, which is what go-to-definition yields for
    -- files that exist only inside the container (e.g. /usr/include/gstreamer-1.0).
    {
        "miversen33/netman.nvim",
        lazy = true,
    },
}
