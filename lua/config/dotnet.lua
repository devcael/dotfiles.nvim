-- Comandos e atalhos do .NET (só em buffers C#)
local dotnet = require("config.utils.dotnet")

local function with_project(fn)
  local csproj = dotnet.find_project()
  if not csproj then
    vim.notify("Nenhum .csproj encontrado acima deste arquivo", vim.log.levels.WARN)
    return
  end
  fn(csproj)
end

local function with_target(fn)
  local target = dotnet.find_target()
  if not target then
    vim.notify("Nenhuma .sln/.slnx/.csproj encontrada", vim.log.levels.WARN)
    return
  end
  fn(target)
end

local M = {}

function M.build()
  with_target(function(t) dotnet.run_in_terminal({ "build", t }, vim.fs.dirname(t)) end)
end

function M.restore()
  with_target(function(t) dotnet.run_in_terminal({ "restore", t }, vim.fs.dirname(t)) end)
end

function M.clean()
  with_target(function(t) dotnet.run_in_terminal({ "clean", t }, vim.fs.dirname(t)) end)
end

function M.test()
  with_target(function(t) dotnet.run_in_terminal({ "test", t }, vim.fs.dirname(t)) end)
end

function M.run()
  with_project(function(p) dotnet.run_in_terminal({ "run", "--project", p }, vim.fs.dirname(p)) end)
end

function M.watch()
  with_project(function(p) dotnet.run_in_terminal({ "watch", "run", "--project", p }, vim.fs.dirname(p)) end)
end

vim.api.nvim_create_user_command("DotnetBuild", M.build, {})
vim.api.nvim_create_user_command("DotnetRestore", M.restore, {})
vim.api.nvim_create_user_command("DotnetClean", M.clean, {})
vim.api.nvim_create_user_command("DotnetTest", M.test, {})
vim.api.nvim_create_user_command("DotnetRun", M.run, {})
vim.api.nvim_create_user_command("DotnetWatch", M.watch, {})

vim.api.nvim_create_autocmd("FileType", {
  pattern = "cs",
  callback = function(ev)
    local function map(lhs, rhs, desc)
      vim.keymap.set("n", lhs, rhs, { buffer = ev.buf, silent = true, desc = desc })
    end

    map("<leader>cb", M.build, "C#: dotnet build")
    map("<leader>cr", M.run, "C#: dotnet run")
    map("<leader>cw", M.watch, "C#: dotnet watch run")
    map("<leader>ct", M.test, "C#: dotnet test")
    map("<leader>cR", M.restore, "C#: dotnet restore")
    map("<leader>cC", M.clean, "C#: dotnet clean")
    map("<leader>cd", function() require("dap").continue() end, "C#: iniciar debug")
    map("<leader>ch", function()
      vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = ev.buf }), { bufnr = ev.buf })
    end, "C#: alternar inlay hints")
  end,
})

return M
