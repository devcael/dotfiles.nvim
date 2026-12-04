-- Helpers .NET compartilhados entre os comandos (config.dotnet) e o debug (config.dap.csharp)
local M = {}

local function dir_of_current_buffer()
  local name = vim.api.nvim_buf_get_name(0)
  if name ~= "" then
    return vim.fs.dirname(name)
  end
  return vim.fn.getcwd()
end

---Sobe as pastas a partir de `start` procurando um arquivo que case com `pattern`.
---@param pattern string  ex: "%.csproj$"
---@param start? string
---@return string|nil path completo do arquivo achado
local function find_up(pattern, start)
  local found = vim.fs.find(function(name)
    return name:match(pattern) ~= nil
  end, { upward = true, path = start or dir_of_current_buffer(), type = "file", limit = 1 })
  return found[1]
end

---.csproj mais próximo do arquivo atual.
function M.find_project(start)
  return find_up("%.csproj$", start)
end

---.sln/.slnx mais próxima do arquivo atual.
function M.find_solution(start)
  return find_up("%.slnx?$", start)
end

---Alvo para build/test: solution se existir, senão o projeto.
function M.find_target(start)
  return M.find_solution(start) or M.find_project(start)
end

---Lê <AssemblyName> do csproj, senão usa o nome do arquivo.
function M.assembly_name(csproj)
  local ok, lines = pcall(vim.fn.readfile, csproj)
  if ok then
    local content = table.concat(lines, "\n")
    local name = content:match("<AssemblyName>%s*([^<%s]+)%s*</AssemblyName>")
    if name then
      return name
    end
  end
  return vim.fn.fnamemodify(csproj, ":t:r")
end

---DLLs de debug já compiladas: bin/Debug/net*/<assembly>.dll (a mais recente primeiro).
function M.find_dlls(csproj)
  local dir = vim.fs.dirname(csproj)
  local dll = M.assembly_name(csproj) .. ".dll"
  local matches = vim.fn.glob(dir .. "/bin/Debug/*/" .. dll, false, true)
  local function mtime(path)
    local stat = vim.uv.fs_stat(path)
    return stat and stat.mtime.sec or 0
  end
  table.sort(matches, function(a, b)
    return mtime(a) > mtime(b)
  end)
  return matches
end

---Roda `dotnet <args>` num split de terminal embaixo.
---@param args string[]
---@param cwd? string
function M.run_in_terminal(args, cwd)
  vim.cmd("botright 15new")
  vim.fn.jobstart(vim.list_extend({ "dotnet" }, args), { term = true, cwd = cwd or vim.fn.getcwd() })
  vim.cmd("startinsert")
end

return M
