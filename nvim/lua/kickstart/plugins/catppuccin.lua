return {
  {
    'catppuccin/nvim',
    name = 'catppuccin',
    priority = 1000,
    config = function()
      require('catppuccin').setup {
        -- Follow `background`: latte when light, mocha when dark
        flavour = 'auto',
        background = {
          light = 'latte',
          dark = 'mocha',
        },
      }

      if vim.fn.has 'mac' == 1 then
        -- AppleInterfaceStyle is 'Dark' in dark mode and unset (non-zero exit) in light mode
        local function apply_background(stdout)
          local background = (stdout or ''):gsub('%s+', '') == 'Dark' and 'dark' or 'light'
          if vim.o.background ~= background then
            vim.o.background = background
          end
        end

        local initial = vim.fn.system 'defaults read -g AppleInterfaceStyle 2>/dev/null'
        vim.o.background = initial:gsub('%s+', '') == 'Dark' and 'dark' or 'light'
        vim.cmd.colorscheme 'catppuccin'

        -- Pick up system appearance changes while nvim is open without blocking the UI
        vim.api.nvim_create_autocmd('FocusGained', {
          group = vim.api.nvim_create_augroup('system-appearance', { clear = true }),
          callback = function()
            vim.system({ 'defaults', 'read', '-g', 'AppleInterfaceStyle' }, { text = true }, function(res)
              vim.schedule(function()
                apply_background(res.stdout)
              end)
            end)
          end,
        })
      else
        vim.cmd.colorscheme 'catppuccin'
      end
    end,
  },
}
