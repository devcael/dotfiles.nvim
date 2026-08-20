local dap = require('dap')

local function codelldb_path()
  local ext = vim.fn.expand("$MASON") .. "/packages/codelldb/extension"
  local adapter = ext .. "/adapter/codelldb" .. (vim.fn.has("win32") == 1 and ".exe" or "")
  local liblldb = vim.fn.has("win32") == 1
      and ext .. "/lldb/bin/liblldb.dll"
      or ext .. "/lldb/lib/liblldb.so"
  return adapter, liblldb
end

local adapter_path, liblldb_path = codelldb_path()

dap.adapters.codelldb = {
  type = 'server',
  port = '${port}',
  executable = {
    command = adapter_path,
    args = { '--port', '${port}', '--liblldb', liblldb_path },
  },
}

local function input_program()
  return vim.fn.input('Executável: ', vim.fn.getcwd() .. '/', 'file')
end

local configs = {
  {
    name = "Launch (arquivo compilado)",
    type = "codelldb",
    request = "launch",
    program = input_program,
    cwd = '${workspaceFolder}',
    stopOnEntry = false,
    args = {},
  },
  {
    name = "Launch (com argumentos)",
    type = "codelldb",
    request = "launch",
    program = input_program,
    cwd = '${workspaceFolder}',
    stopOnEntry = false,
    args = function()
      return vim.split(vim.fn.input('Argumentos: '), " ", { trimempty = true })
    end,
  },
  {
    name = "Attach a processo",
    type = "codelldb",
    request = "attach",
    pid = require('dap.utils').pick_process,
    cwd = '${workspaceFolder}',
  },
}

dap.configurations.c = configs
dap.configurations.cpp = configs
