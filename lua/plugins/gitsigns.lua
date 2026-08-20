return {
  "lewis6991/gitsigns.nvim",
  event = { "BufReadPre", "BufNewFile" }, -- Carrega o plugin apenas quando um arquivo for aberto
  config = function()
    require("gitsigns").setup({
      -- Sinais visuais na barra lateral (pode customizar os caracteres se quiser)
      signs = {
        add          = { text = "┃" },
        change       = { text = "┃" },
        delete       = { text = "_" },
        topdelete    = { text = "‾" },
        changedelete = { text = "~" },
        untracked    = { text = "┆" },
      },

      -- Configuração de atalhos nativos do gitsigns
      on_attach = function(bufnr)
        local gitsigns = require("gitsigns")

        local function map(mode, l, r, opts)
          opts = opts or {}
          opts.buffer = bufnr
          vim.keymap.set(mode, l, r, opts)
        end

        -- ==========================================
        -- NAVEGAÇÃO ENTRE ALTERAÇÕES (HUNKS)
        -- ==========================================
        -- Avança para a próxima alteração no arquivo atual
        map("n", "]c", function()
          if vim.wo.diff then
            vim.cmd.feedkeys(vim.api.nvim_replace_termcodes("]c", true, true, true), "n", false)
          else
            gitsigns.nav_hunk("next")
          end
        end, { desc = "Git: Próxima alteração (hunk)" })

        -- Volta para a alteração anterior no arquivo atual
        map("n", "[c", function()
          if vim.wo.diff then
            vim.cmd.feedkeys(vim.api.nvim_replace_termcodes("[c", true, true, true), "n", false)
          else
            gitsigns.nav_hunk("prev")
          end
        end, { desc = "Git: Alteração anterior (hunk)" })

        -- ==========================================
        -- AÇÕES (RESET E VISUALIZAÇÃO)
        -- ==========================================
        -- Preview: Mostra o que mudou na linha atual em uma janela flutuante (estilo inline diff)
        map("n", "<leader>gp", gitsigns.preview_hunk, { desc = "Git: Ver alteração da linha" })

        -- Reset Hunk: Reseta APENAS o bloco de código alterado sob o cursor (muito útil!)
        map("n", "<leader>gr", gitsigns.reset_hunk, { desc = "Git: Resetar este bloco (hunk)" })

        -- Reset Buffer: Reseta o arquivo inteiro para o estado do Git
        map("n", "<leader>gR", gitsigns.reset_buffer, { desc = "Git: Resetar arquivo inteiro" })

        -- Blame: Mostra quem alterou a linha atual na mesma janela flutuante
        map("n", "<leader>gb", gitsigns.blame_line, { desc = "Git: Ver quem alterou a linha (Blame)" })
      end,
    })
  end,
}
