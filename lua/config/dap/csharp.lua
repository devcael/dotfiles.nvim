local dap = require("dap")
local dotnet = require("config.utils.dotnet")

-- netcoredbg instalado pelo Mason (config/lsp/setup.lua instala automaticamente)
local function netcoredbg_path()
  local exe = vim.fn.has("win32") == 1 and "netcoredbg.exe" or "netcoredbg"
  local mason = vim.fn.expand("$MASON") .. "/packages/netcoredbg/netcoredbg/" .. exe
  if vim.fn.filereadable(mason) == 1 then
    return mason
  end
  local on_path = vim.fn.exepath("netcoredbg")
  return on_path ~= "" and on_path or mason
end

-- O nome "coreclr" é o que o Roslyn (code lens "Debug Test") espera.
dap.adapters.coreclr = {
  type = "executable",
  command = netcoredbg_path(),
  args = { "--interpreter=vscode" },
  options = { detached = false },
}
dap.adapters.netcoredbg = dap.adapters.coreclr

---Compila o projeto atual e devolve o caminho da DLL (pergunta se houver mais de um TFM).
---Roda dentro de corrotina do nvim-dap, por isso pode usar yield.
local function build_and_pick_dll()
  local csproj = dotnet.find_project()
  if not csproj then
    return vim.fn.input("DLL: ", vim.fn.getcwd() .. "/bin/Debug/", "file")
  end

  vim.notify("dotnet build: " .. vim.fn.fnamemodify(csproj, ":t"), vim.log.levels.INFO)
  local result = vim.system({ "dotnet", "build", csproj, "-c", "Debug", "--nologo", "-v", "q" }, { text = true }):wait()
  if result.code ~= 0 then
    vim.notify("dotnet build falhou:\n" .. (result.stdout or "") .. (result.stderr or ""), vim.log.levels.ERROR)
    return dap.ABORT
  end

  local dlls = dotnet.find_dlls(csproj)
  if #dlls == 0 then
    vim.notify("Nenhuma DLL em bin/Debug/*/ (o projeto é executável?)", vim.log.levels.ERROR)
    return dap.ABORT
  end
  if #dlls == 1 then
    return dlls[1]
  end

  local co = coroutine.running()
  vim.ui.select(dlls, { prompt = "Qual DLL?" }, function(choice)
    coroutine.resume(co, choice or dap.ABORT)
  end)
  return coroutine.yield()
end

---cwd = pasta do .csproj (appsettings.json, wwwroot, etc. ficam relativos a ela)
local function project_cwd()
  local csproj = dotnet.find_project()
  return csproj and vim.fs.dirname(csproj) or vim.fn.getcwd()
end

local dev_env = {
  ASPNETCORE_ENVIRONMENT = "Development",
  DOTNET_ENVIRONMENT = "Development",
}

dap.configurations.cs = {
  {
    type = "coreclr",
    name = "Launch: build + debug (projeto atual)",
    request = "launch",
    program = build_and_pick_dll,
    cwd = project_cwd,
    env = dev_env,
    stopAtEntry = false,
    console = "integratedTerminal",
  },
  {
    type = "coreclr",
    name = "Launch: build + debug (com argumentos)",
    request = "launch",
    program = build_and_pick_dll,
    cwd = project_cwd,
    env = dev_env,
    args = function()
      return vim.split(vim.fn.input("Argumentos: "), " ", { trimempty = true })
    end,
    stopAtEntry = false,
    console = "integratedTerminal",
  },
  {
    type = "coreclr",
    name = "Launch: DLL já compilada (escolher caminho)",
    request = "launch",
    program = function()
      return vim.fn.input("DLL: ", vim.fn.getcwd() .. "/bin/Debug/", "file")
    end,
    cwd = project_cwd,
    env = dev_env,
    console = "integratedTerminal",
  },
  {
    type = "coreclr",
    name = "Attach: processo .NET em execução",
    request = "attach",
    processId = require("dap.utils").pick_process,
  },
}
