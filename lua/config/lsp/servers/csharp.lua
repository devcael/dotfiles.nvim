-- C# / .NET (Roslyn language server oficial da Microsoft)
--
-- Instalação do servidor (precisa do .NET SDK 10+ e de ~/.dotnet/tools no PATH):
--   dotnet tool install --global roslyn-language-server --prerelease
-- Atualizar:
--   dotnet tool update --global roslyn-language-server --prerelease
--
-- Baseado em lsp/roslyn_ls.lua do nvim-lspconfig (funciona com o nvim 0.11,
-- sem depender do roslyn.nvim que exige 0.12+).
local M = {}

local uv = vim.uv or vim.loop

M.filetypes = { "cs" }

-- `--autoLoadProjects`: o servidor acha e abre a .sln/.slnx/.csproj do workspace sozinho.
M.cmd = {
  "roslyn-language-server",
  "--stdio",
  "--autoLoadProjects",
}

local group = vim.api.nvim_create_augroup("config.roslyn_ls", { clear = true })

---Pede diagnósticos de novo (o Roslyn usa pull diagnostics dinâmico).
---@param client vim.lsp.Client
local function refresh_diagnostics(client)
  local registrations = client.dynamic_capabilities
      and client.dynamic_capabilities.capabilities
      and client.dynamic_capabilities.capabilities.diagnosticProvider
      or {}

  local identifiers = vim.iter(registrations):map(function(cap)
    return cap.registerOptions and cap.registerOptions.identifier
  end):totable()

  for buf, _ in pairs(client.attached_buffers) do
    if vim.api.nvim_buf_is_loaded(buf) then
      for _, identifier in pairs(identifiers) do
        client:request(vim.lsp.protocol.Methods.textDocument_diagnostic, {
          identifier = identifier,
          textDocument = vim.lsp.util.make_text_document_params(buf),
        }, nil, buf)
      end
    end
  end
end

M.handlers = {
  ["workspace/projectInitializationComplete"] = function(_, _, ctx)
    vim.notify("Roslyn: projeto carregado", vim.log.levels.INFO, { title = "roslyn_ls" })
    local client = vim.lsp.get_client_by_id(ctx.client_id)
    if client then
      refresh_diagnostics(client)
    end
    return vim.NIL
  end,
  ["razor/provideDynamicFileInfo"] = function()
    -- Razor/Blazor (.razor/.cshtml) não é suportado nesta config.
    return vim.NIL
  end,
}

---@param bufname string
local function is_decompiled(bufname)
  local _, endpos = bufname:find("[/\\]MetadataAsSource[/\\]")
  if endpos == nil then
    return false
  end
  return vim.fn.finddir(bufname:sub(1, endpos), uv.os_tmpdir()) ~= ""
end

---Raiz = pasta da .sln/.slnx; se não tiver, pasta do .csproj.
M.root_dir = function(bufnr, cb)
  local bufname = vim.api.nvim_buf_get_name(bufnr)

  if is_decompiled(bufname) then
    -- Código decompilado ("go to definition" em lib externa): reaproveita o client atual.
    local client = vim.lsp.get_clients({ name = "roslyn_ls" })[1]
    if client then
      cb(client.config.root_dir)
    end
    return
  end

  local root = vim.fs.root(bufnr, function(name)
    return name:match("%.slnx?$") ~= nil
  end)

  if not root then
    root = vim.fs.root(bufnr, function(name)
      return name:match("%.csproj$") ~= nil
    end)
  end

  if root then
    cb(root)
  end
end

---@param client vim.lsp.Client
---@param action table
local function apply_action(client, action)
  if action.edit then
    vim.lsp.util.apply_workspace_edit(action.edit, client.offset_encoding)
  end
  if action.command then
    client:exec_cmd(action.command)
  end
end

-- Comandos customizados que o Roslyn devolve em completions / code actions.
M.commands = {
  ["roslyn.client.completionComplexEdit"] = function(command, ctx)
    local client = assert(vim.lsp.get_client_by_id(ctx.client_id))
    local args = command.arguments or {}
    local uri, edit = args[1], args[2]

    if uri and edit and edit.newText and edit.range then
      vim.lsp.util.apply_workspace_edit({
        changes = { [uri.uri] = { { range = edit.range, newText = edit.newText } } },
      }, client.offset_encoding)
    else
      vim.notify("roslyn_ls: completionComplexEdit inesperado: " .. vim.inspect(args), vim.log.levels.WARN)
    end
  end,

  ["roslyn.client.nestedCodeAction"] = function(command, ctx)
    local client = assert(vim.lsp.get_client_by_id(ctx.client_id))
    local arg = command.arguments and command.arguments[1]
    if type(arg) ~= "table" then
      vim.notify("roslyn_ls: argumentos de nestedCodeAction inválidos", vim.log.levels.ERROR)
      return
    end

    local function handle(action)
      if not action then
        return
      end

      if action.data and not action.edit and not action.command then
        client:request("codeAction/resolve", action, function(err, resolved)
          if err then
            vim.notify(err.message or tostring(err), vim.log.levels.ERROR)
            return
          end
          handle(resolved)
        end, ctx.bufnr)
        return
      end

      local nested = vim.islist(action) and action or action.NestedCodeActions
      if type(nested) ~= "table" or vim.tbl_isempty(nested) then
        apply_action(client, action)
        return
      end
      if #nested == 1 then
        handle(nested[1])
        return
      end

      vim.ui.select(nested, {
        prompt = action.title or "Escolha a code action",
        format_item = function(item)
          return item.title or (item.command and item.command.title) or "Sem nome"
        end,
      }, handle)
    end

    handle(arg)
  end,

  ["roslyn.client.fixAllCodeAction"] = function(command, ctx)
    local client = assert(vim.lsp.get_client_by_id(ctx.client_id))
    local arg = command.arguments and command.arguments[1]
    local flavors = type(arg) == "table" and arg.FixAllFlavors
    if type(flavors) ~= "table" or vim.tbl_isempty(flavors) then
      vim.notify("roslyn_ls: fixAllCodeAction sem FixAllFlavors", vim.log.levels.WARN)
      return
    end

    vim.ui.select(flavors, { prompt = "Fix All - escopo:" }, function(scope)
      if not scope then
        return
      end
      client:request("codeAction/resolveFixAll", {
        title = command.title,
        data = arg,
        scope = scope,
      }, function(err, resolved)
        if err then
          vim.notify("roslyn_ls: " .. (err.message or tostring(err)), vim.log.levels.ERROR)
        elseif resolved then
          apply_action(client, resolved)
        end
      end, ctx.bufnr)
    end)
  end,
}

---Autocmds extras (chamar dentro do on_attach).
---@param client vim.lsp.Client
---@param bufnr integer
function M.on_attach(client, bufnr)
  if vim.api.nvim_get_autocmds({ buffer = bufnr, group = group })[1] then
    return
  end

  vim.api.nvim_create_autocmd({ "BufWritePost", "InsertLeave" }, {
    group = group,
    buffer = bufnr,
    desc = "roslyn_ls: atualiza diagnósticos",
    callback = function()
      refresh_diagnostics(client)
    end,
  })

  if vim.lsp.inlay_hint then
    vim.lsp.inlay_hint.enable(true, { bufnr = bufnr })
  end
end

-- Sem esse `dynamicRegistration` o Roslyn não manda diagnósticos.
M.capabilities = {
  textDocument = {
    diagnostic = { dynamicRegistration = true },
  },
}

M.settings = {
  ["csharp|background_analysis"] = {
    dotnet_analyzer_diagnostics_scope = "fullSolution",
    dotnet_compiler_diagnostics_scope = "fullSolution",
  },
  ["csharp|inlay_hints"] = {
    csharp_enable_inlay_hints_for_implicit_object_creation = true,
    csharp_enable_inlay_hints_for_implicit_variable_types = true,
    csharp_enable_inlay_hints_for_lambda_parameter_types = true,
    csharp_enable_inlay_hints_for_types = true,
    dotnet_enable_inlay_hints_for_indexer_parameters = true,
    dotnet_enable_inlay_hints_for_literal_parameters = true,
    dotnet_enable_inlay_hints_for_object_creation_parameters = true,
    dotnet_enable_inlay_hints_for_other_parameters = true,
    dotnet_enable_inlay_hints_for_parameters = true,
    dotnet_suppress_inlay_hints_for_parameters_that_differ_only_by_suffix = true,
    dotnet_suppress_inlay_hints_for_parameters_that_match_argument_name = true,
    dotnet_suppress_inlay_hints_for_parameters_that_match_method_intent = true,
  },
  ["csharp|symbol_search"] = {
    dotnet_search_reference_assemblies = true,
  },
  ["csharp|completion"] = {
    dotnet_show_name_completion_suggestions = true,
    dotnet_show_completion_items_from_unimported_namespaces = true,
    dotnet_provide_regex_completions = true,
  },
  ["csharp|code_lens"] = {
    dotnet_enable_references_code_lens = true,
  },
}

return M
