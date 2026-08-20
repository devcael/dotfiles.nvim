return {
  {
    "Civitasv/cmake-tools.nvim",
    dependencies = { "mfussenegger/nvim-dap" },
    ft = { "c", "cpp", "cmake" },
    config = function()
      require("cmake-tools").setup({
        cmake_command = "cmake",
        cmake_build_directory = "build/${variant:buildType}",
        cmake_soft_link_compile_commands = true,
        cmake_compile_commands_from_lsp = false,
        cmake_kits_path = nil,
        cmake_variants_message = {
          short = { show = true },
          long = { show = true, max_length = 40 },
        },
        cmake_dap_configuration = {
          name = "cpp",
          type = "codelldb",
          request = "launch",
        },
        cmake_executor = {
          name = "terminal",
        },
        cmake_terminal = {
          name = "terminal",
          opts = {
            position = "botright",
            size = 15,
          },
        },
      })
    end,
  },
}
