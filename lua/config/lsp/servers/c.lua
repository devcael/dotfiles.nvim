local M = {}

M.filetypes = { "c", "cpp", "objc", "objcpp", "cuda" }

M.cmd = {
  "clangd",
  "--background-index",
  "--clang-tidy",
  "--completion-style=detailed",
  "--header-insertion=iwyu",
  "--function-arg-placeholders",
  "--fallback-style=llvm",
}

M.root_markers = {
  "compile_commands.json",
  "compile_flags.txt",
  "CMakeLists.txt",
  ".clangd",
  ".git",
}

M.init_options = {
  usePlaceholders = true,
  completeUnimported = true,
  clangdFileStatus = true,
}

return M
