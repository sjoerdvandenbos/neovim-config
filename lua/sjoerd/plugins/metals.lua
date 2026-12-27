-- Scala via Metals. nvim-metals starts its own client (not through
-- nvim-lspconfig, whose 'metals' config stays disabled: running both breaks
-- things), so the devcontainer wrapper in lspconfig.lua doesn't apply here.
-- The LspAttach autocmd there still fires, so the usual keymaps and
-- completion work in Scala buffers too.
--
-- Needs `cs` (Coursier, from home-manager) to download Metals into
-- stdpath("cache")/nvim-metals on first use: run :MetalsInstall once.
-- Metals itself runs on the project's JDK, resolved through mise.
return {
  'scalameta/nvim-metals',
  ft = { 'scala', 'sbt' },
  dependencies = { 'nvim-lua/plenary.nvim' },
  config = function(plugin)
    -- JAVA_HOME for the project that holds `dir`: whatever mise pins there
    -- (mise.toml / .tool-versions, walking up), else the inherited JAVA_HOME.
    local function java_home(dir)
      if vim.fn.executable('mise') == 1 then
        local res = vim.system({ 'mise', 'where', 'java' }, { cwd = dir, text = true }):wait()
        if res.code == 0 and res.stdout ~= '' then
          return vim.trim(res.stdout)
        end
      end
      return vim.env.JAVA_HOME
    end

    local function make_config(bufnr)
      local config = require('metals').bare_config()

      -- Push metals/status into vim.g.metals_status (shown in the statusline,
      -- see core/set.lua) instead of a popup per message.
      config.init_options.statusBarProvider = 'on'

      -- Shown only while inlay hints are on: toggle with
      -- :lua vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled())
      config.settings = {
        inlayHints = {
          inferredTypes = { enable = true },
          implicitArguments = { enable = true },
          typeParameters = { enable = true },
        },
      }

      local dir = vim.fs.dirname(vim.api.nvim_buf_get_name(bufnr))
      local jh = java_home(dir)
      if jh then
        -- javaHome is what Metals hands to Bloop/sbt and uses to index the JDK;
        -- the server process itself only looks at JAVA_HOME / PATH.
        config.settings.javaHome = jh
        config.cmd_env = {
          JAVA_HOME = jh,
          PATH = jh .. '/bin:' .. vim.env.PATH,
        }
      elseif vim.fn.executable('java') == 0 then
        return nil
      end

      return config
    end

    vim.api.nvim_create_autocmd('FileType', {
      group = vim.api.nvim_create_augroup('sjoerd.metals', {}),
      pattern = plugin.ft,
      callback = function(event)
        local config = make_config(event.buf)
        if not config then
          vim.notify_once(
            'nvim-metals: no JDK found. Pin one for this project (`mise use java@temurin-25`) and reopen the file.',
            vim.log.levels.WARN
          )
          return
        end
        require('metals').initialize_or_attach(config)
      end,
    })
  end,
}
