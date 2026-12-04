return {
  "MeanderingProgrammer/render-markdown.nvim",
  dependencies = { "nvim-tree/nvim-web-devicons" },
  ft = { "markdown" },
  keys = {
    { "<leader>mt", "<cmd>RenderMarkdown toggle<CR>", desc = "Markdown: ativar/desativar render" },
  },
  opts = {},
}
