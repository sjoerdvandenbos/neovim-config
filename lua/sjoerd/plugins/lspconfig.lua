return {
    'neovim/nvim-lspconfig',
    event = {'BufReadPre', 'BufNewFile'},
    dependencies = {
      {'mason-org/mason-lspconfig.nvim'},
      {'jedrzejboczar/devcontainers.nvim'},
    },
    config = function()
      -- Save every file a workspace edit touches. Rename and code actions
      -- (including ones a server applies later via workspace/applyEdit, like
      -- Metals and HLS do) all go through apply_workspace_edit. Without this,
      -- edits to files that weren't open land in hidden, modified buffers.
      local apply_workspace_edit = vim.lsp.util.apply_workspace_edit
      vim.lsp.util.apply_workspace_edit = function(edit, position_encoding, ...)
        local result = apply_workspace_edit(edit, position_encoding, ...)
        local uris = {}
        for uri in pairs(edit.changes or {}) do uris[uri] = true end
        for _, change in ipairs(edit.documentChanges or {}) do
          if change.textDocument then
            uris[change.textDocument.uri] = true
          elseif change.kind == 'rename' then
            uris[change.newUri] = true
          elseif change.kind == 'create' then
            uris[change.uri] = true
          end
        end
        for uri in pairs(uris) do
          local buf = vim.uri_to_bufnr(uri)
          if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].modified
              and vim.bo[buf].buftype == '' then
            vim.api.nvim_buf_call(buf, function() vim.cmd('silent update') end)
          end
        end
        return result
      end

      -- Nvim maps grn (rename), gra (code action), grr (references),
      -- gri (implementation), grt (type definition), gO (document symbols),
      -- K (hover) and i_CTRL-S (signature help) on its own, and sets
      -- 'omnifunc', 'tagfunc' and 'formatexpr'. See :help lsp-defaults.
      vim.api.nvim_create_autocmd('LspAttach', {
        group = vim.api.nvim_create_augroup('sjoerd.lsp', {}),
        callback = function(event)
          local client = assert(vim.lsp.get_client_by_id(event.data.client_id))
          local opts = {buffer = event.buf}

          vim.keymap.set("n", "<leader>rn", vim.lsp.buf.rename, opts)            -- rename symbol
          vim.keymap.set({"n", "v"}, "<leader>ca", vim.lsp.buf.code_action, opts) -- code actions / refactor
          vim.keymap.set("n", "<leader>gd", vim.lsp.buf.definition, opts)         -- go to definition
          vim.keymap.set("n", "<leader>gh", vim.lsp.buf.signature_help, opts)     -- signature help (insert mode: <C-s>)

          -- Signature help that lives alongside the completion menu:
          -- - opens after typing a trigger character (usually '(' and ',')
          -- - sits above the cursor, since the completion menu opens below
          -- - stays open while typing arguments and refreshes on each change,
          --   so the active-parameter highlight follows along
          -- - closes on ')' (reopening for an enclosing call if there is one),
          --   on leaving insert mode, or on a normal-mode cursor move.
          -- Moving the cursor into existing parens doesn't trigger it: use
          -- <C-s> (insert) or <leader>gh (normal) there.
          if client:supports_method('textDocument/signatureHelp') then
            local triggers = vim.tbl_get(client.server_capabilities,
              'signatureHelpProvider', 'triggerCharacters') or { '(', ',' }
            local sig_opts = {
              focusable = false,
              silent = true,
              anchor_bias = 'above',
              close_events = { 'CursorMoved', 'InsertLeave' },
            }
            local function sig_win()
              local win = vim.b[event.buf].lsp_floating_preview
              return win and vim.api.nvim_win_is_valid(win) and win or nil
            end
            -- TextChangedP: with autocomplete the menu is often open while
            -- typing, and then only TextChangedP fires, not TextChangedI.
            vim.api.nvim_create_autocmd({ 'TextChangedI', 'TextChangedP' }, {
              group = vim.api.nvim_create_augroup('sjoerd.lsp.sighelp.' .. event.buf, {}),
              buffer = event.buf,
              callback = function()
                local col = vim.api.nvim_win_get_cursor(0)[2]
                local char = vim.api.nvim_get_current_line():sub(col, col)
                local win = sig_win()
                if char == ')' and win then
                  vim.schedule(function() pcall(vim.api.nvim_win_close, win, true) end)
                end
                if vim.tbl_contains(triggers, char) or win then
                  vim.schedule(function() vim.lsp.buf.signature_help(sig_opts) end)
                end
              end,
            })
          end

          -- <C-e> in insert mode: cancel the completion menu if it's open,
          -- else close the LSP float (signature help / hover), else the
          -- default i_CTRL-E. Window closing is scheduled because expr
          -- mappings run under textlock.
          vim.keymap.set('i', '<C-e>', function()
            if vim.fn.pumvisible() == 1 then return '<C-e>' end
            local win = vim.b.lsp_floating_preview
            if win and vim.api.nvim_win_is_valid(win) then
              vim.schedule(function() pcall(vim.api.nvim_win_close, win, true) end)
              return ''
            end
            return '<C-e>'
          end, { buffer = event.buf, expr = true, desc = 'Cancel completion / close LSP float' })

          -- Lets <C-y> apply snippets, import edits and commands from the
          -- items 'omnifunc' feeds into the completion menu.
          if client:supports_method('textDocument/completion') then
            vim.lsp.completion.enable(true, client.id, event.buf, { autotrigger = true })
          end
        end,
      })

      vim.lsp.config('nixd', {
        filetypes = { 'nix' },
        settings = {
          nixd = {
            options = {
              home_manager = {
                expr = '(import <home-manager/modules> { configuration = ~/.config/home-manager/home.nix; }).options',
              },
            },
            nixpkgs = {
              expr = 'import <nixpkgs> { }',
            },
            formatting = {
              command = { 'nixfmt' },
            },
          },
        },
      })

      if vim.fn.executable('nixd') == 1 then
        vim.lsp.enable('nixd')
      end

      -- Haskell, from home-manager (pkgs.haskell-language-server). The wrapper
      -- picks the haskell-language-server-<ghc> binary matching the project's
      -- GHC; nixpkgs builds it for 9.10.3 only.
      if vim.fn.executable('haskell-language-server-wrapper') == 1 then
        vim.lsp.enable('hls')
      end

      -- lazydev.nvim supplies workspace.library and the `vim` global.
      vim.lsp.config('lua_ls', {
        settings = {
          Lua = {
            runtime = { version = 'LuaJIT' },
            workspace = { checkThirdParty = false },
            telemetry = { enable = false },
          },
        },
      })

      require('mason-lspconfig').setup()

      -- Python. Enabled explicitly rather than through Mason because in a
      -- devcontainer project the server lives in the container (postcreate pip-
      -- installs it there). Outside one it uses the host copy from Mason
      -- (`:MasonInstall basedpyright`, done 2026-10-31).
      -- Its root markers include pyrightconfig.json, which devcontainers.nvim
      -- needs: the root must be the folder holding .devcontainer/.
      vim.lsp.enable('basedpyright')

      -- Start language servers inside the project's devcontainer when the
      -- project has a .devcontainer/ directory. lsp_cmd() falls back to running
      -- the server on the host when it does not, so wrapping every server is
      -- safe. Runs after the servers are enabled: `cmd` is only resolved once a
      -- buffer attaches.
      local devcontainers = require('devcontainers')
      local servers = require('mason-lspconfig').get_installed_servers()
      vim.list_extend(servers, { 'nixd', 'lua_ls', 'basedpyright', 'hls' })

      local wrapped = {}
      for _, name in ipairs(servers) do
        if not wrapped[name] then
          wrapped[name] = true
          local cmd = vim.lsp.config[name] and vim.lsp.config[name].cmd
          if cmd then
            local in_container = devcontainers.lsp_cmd(cmd)
            vim.lsp.config(name, {
              cmd = function(dispatchers, config)
                if config.root_dir then
                  return in_container(dispatchers, config)
                end
                -- A loose file with no root marker gets no root_dir, and
                -- lsp_cmd() hard-errors on that instead of falling back. No
                -- root also means no .devcontainer/ to find, so run on host.
                if type(cmd) == 'function' then
                  return cmd(dispatchers, config)
                end
                return vim.lsp.rpc.start(cmd, dispatchers, {
                  cwd = config.cmd_cwd,
                  env = config.cmd_env,
                  detached = config.detached,
                })
              end,
            })
          end
        end
      end
    end,
}
