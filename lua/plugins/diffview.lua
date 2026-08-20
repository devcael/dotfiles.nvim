return {
  "sindrets/diffview.nvim",
  dependencies = { "nvim-tree/nvim-web-devicons" }, -- Opcional, para ícones bonitos
  config = function()
    -- ISSO CORRIGE O ERRO: Importa o módulo de ações do plugin
    local actions = require("diffview.actions")

    require("diffview").setup({
      keymaps = {
        view = {
          -- Atalhos válidos dentro das janelas de diff
          { "n", "<leader>e", "<cmd>DiffviewToggleFiles<CR>", { desc = "Toggle do painel de arquivos" } },
        },
        file_panel = {
          -- Atalhos válidos dentro do painel lateral de arquivos
          { "n", "j",      actions.next_entry,    { desc = "Ir para o próximo arquivo" } },
          { "n", "<down>", actions.next_entry,    { desc = "Ir para o próximo arquivo" } },
          { "n", "k",      actions.prev_entry,    { desc = "Ir para o arquivo anterior" } },
          { "n", "<up>",   actions.prev_entry,    { desc = "Ir para o arquivo anterior" } },
          { "n", "<CR>",   actions.select_entry,  { desc = "Abrir o diff do arquivo selecionado" } },
          { "n", "o",      actions.select_entry,  { desc = "Abrir o diff do arquivo selecionado" } },
          { "n", "R",      actions.refresh_files, { desc = "Atualizar a lista" } },
        },
      },
    })

    -- Atalhos Globais (Configurados aqui dentro para organização)
    vim.keymap.set('n', '<leader>gd', '<cmd>DiffviewOpen main<CR>', { desc = 'Git: Abrir Diffview contra main' })
    vim.keymap.set('n', '<leader>gh', '<cmd>DiffviewOpen<CR>', { desc = 'Git: Abrir Diffview local' })
    vim.keymap.set('n', '<leader>gc', '<cmd>DiffviewClose<CR>', { desc = 'Git: Fechar Diffview' })

    -- Atalhos de navegação sequencial rápida (Avançar/Voltar arquivos)
    vim.keymap.set('n', ']f', '<cmd>DiffviewNextFile<CR>', { desc = 'Git: Próximo arquivo no diff' })
    vim.keymap.set('n', '[f', '<cmd>DiffviewPrevFile<CR>', { desc = 'Git: Arquivo anterior no diff' })
  end
}
