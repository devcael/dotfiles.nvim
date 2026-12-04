return {
  "stevearc/oil.nvim",
  lazy = false, -- necessário para substituir o netrw ao abrir diretórios
  dependencies = { "nvim-tree/nvim-web-devicons" },
  config = function()
    local oil = require("oil")

    oil.setup({
      default_file_explorer = true,
      columns = { "icon" },
      view_options = {
        show_hidden = true, -- mostra arquivos escondidos
      },
      float = {
        max_width = 0.5,
        max_height = 0.7,
        border = "rounded",
      },
      keymaps = {
        ["q"] = "actions.close",
      },
    })

    local opts = { silent = true }

    -- Mantém os mesmos mappings que existiam no neo-tree
    -- <A-e>: toggle do explorer (antes: Neotree left toggle)
    vim.keymap.set("n", "<A-e>", function() oil.toggle_float() end, opts)
    -- -: abre o explorer na janela atual (antes: Neotree toggle, position = "current")
    vim.keymap.set("n", "-", "<cmd>Oil<cr>", opts)
    -- <leader>nf: abre o explorer revelando o arquivo atual (antes: Neotree left reveal)
    vim.keymap.set("n", "<leader>nf", function()
      vim.cmd("topleft vsplit")
      vim.cmd("vertical resize 40")
      oil.open()
    end, opts)
  end,
}
