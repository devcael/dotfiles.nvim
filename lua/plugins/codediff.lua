return {
  "esmuellert/codediff.nvim",
  cmd = "CodeDiff",
  opts = {
    explorer = {
      position = "bottom", -- tela alta: explorer embaixo em vez de à esquerda
      height = 15,
    },
  },
  keys = {
    { "<leader>gv", "<cmd>CodeDiff<CR>",         desc = "CodeDiff: explorer (mudanças locais)" },
    { "<leader>gV", "<cmd>CodeDiff main...<CR>", desc = "CodeDiff: explorer contra main" },
    { "<leader>gl", "<cmd>CodeDiff history<CR>", desc = "CodeDiff: histórico" },
  },
}
