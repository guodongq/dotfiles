-- Language intelligence: LSP servers, formatters and Mason tooling (all in one place).
-- Add a new language in `servers` / `formatters` / `tools` below.

local ts_inlay_hints = {
	inlayHints = {
		parameterNames = { enabled = "literals" },
		parameterTypes = { enabled = true },
		propertyDeclarationTypes = { enabled = true },
		functionLikeReturnTypes = { enabled = true },
	},
}

local function python_path(root_dir)
	if root_dir then
		for _, dir in ipairs({ ".venv", "venv" }) do
			local python = vim.fs.joinpath(root_dir, dir, "bin", "python")
			if vim.fn.executable(python) == 1 then
				return python
			end
		end
	end
	if vim.env.VIRTUAL_ENV then
		local python = vim.fs.joinpath(vim.env.VIRTUAL_ENV, "bin", "python")
		if vim.fn.executable(python) == 1 then
			return python
		end
	end
	local parent = root_dir and vim.fs.dirname(root_dir)
	local venv = parent
		and vim.fs.find(".venv", { path = parent, upward = true, stop = vim.uv.os_homedir(), type = "directory" })[1]
	local python = venv and vim.fs.joinpath(venv, "bin", "python")
	if python and vim.fn.executable(python) == 1 then
		return python
	end
end

-- 1. LSP servers (keyed by nvim-lspconfig name; inlay hints toggle via <leader>uh)
local servers = {
	bashls = {},
	buf_ls = {}, -- from Homebrew
	clangd = {
		cmd = {
			"clangd",
			"--background-index",
			"--clang-tidy",
			"--completion-style=detailed",
			"--header-insertion=iwyu",
			"--fallback-style=llvm",
		},
	},
	copilot = {}, -- Inline completion & Next edit suggestions, see plugins/ai.lua
	eslint = { settings = { format = false } },
	gopls = {
		settings = {
			gopls = {
				gofumpt = true,
				staticcheck = true,
				hints = {
					assignVariableTypes = true,
					compositeLiteralFields = true,
					constantValues = true,
					functionTypeParameters = true,
					parameterNames = true,
					rangeVariableTypes = true,
				},
			},
		},
	},
	jsonls = {
		before_init = function(_, config) config.settings.json.schemas = require("schemastore").json.schemas() end,
		settings = {
			json = { validate = { enable = true } },
		},
	},
	lua_ls = {
		settings = {
			Lua = {
				workspace = { checkThirdParty = false, library = { vim.env.VIMRUNTIME } },
			},
		},
	},
	pyright = {
		settings = {
			pyright = { disableOrganizeImports = true },
			python = {
				analysis = {
					-- Leave unused/duplicate lint checks to Ruff so diagnostics don't duplicate.
					diagnosticSeverityOverrides = {
						reportUnusedImport = "none",
						reportUnusedVariable = "none",
						reportDuplicateImport = "none",
					},
				},
			},
		},
		on_init = function(client)
			local python = python_path(client.root_dir)
			if python then
				client.settings = vim.tbl_deep_extend("force", client.settings or {}, {
					python = { pythonPath = python },
				})
				client:notify("workspace/didChangeConfiguration", { settings = client.settings })
			end
		end,
	},
	ruff = {}, -- Live Python lint diagnostics and code actions
	vtsls = {
		settings = {
			vtsls = { autoUseWorkspaceTsdk = true },
			typescript = ts_inlay_hints,
			javascript = ts_inlay_hints,
		},
	},
	yamlls = {
		before_init = function(_, config) config.settings.yaml.schemas = require("schemastore").yaml.schemas() end,
		settings = {
			yaml = { schemaStore = { enable = false, url = "" } },
		},
	},
}

-- 2. Formatters by filetype (unlisted filetypes fall back to LSP)
local formatters = {
	go = { "goimports", "gofumpt" },
	javascript = { "prettier" },
	javascriptreact = { "prettier" },
	json = { "prettier" },
	jsonc = { "prettier" },
	lua = { "stylua" },
	markdown = { "prettier" },
	proto = { "buf" }, -- from Homebrew
	python = { "ruff_organize_imports", "ruff_format" },
	typescript = { "prettier" },
	typescriptreact = { "prettier" },
	yaml = { "prettier" },
}

-- Non-LSP Mason packages (servers above install automatically via mason-lspconfig).
local tools = { "gofumpt", "goimports", "prettier", "stylua" }

-- Fall back to the full line when a line has diagnostics outside the cursor column (e.g. col-0 Ruff N999).
local function code_action()
	if vim.fn.mode() == "n" then
		local row, col = unpack(vim.api.nvim_win_get_cursor(0))
		local diags = vim.diagnostic.get(0, { lnum = row - 1 })
		local on_cursor = vim.iter(diags)
			:any(function(d) return col >= d.col and (d.end_lnum > row - 1 or col <= d.end_col) end)
		if #diags > 0 and not on_cursor then
			local len = #vim.api.nvim_get_current_line()
			return vim.lsp.buf.code_action({ range = { start = { row, 0 }, ["end"] = { row, len } } })
		end
	end
	vim.lsp.buf.code_action()
end

local function on_attach(event)
	local client = vim.lsp.get_client_by_id(event.data.client_id)
	if not client then
		return
	end

	-- Guard each mapping by server capability so Copilot never hijacks non-code files.
	local function map(method, key, action, desc, mode)
		if client:supports_method("textDocument/" .. method, event.buf) then
			vim.keymap.set(mode or "n", key, action, { buffer = event.buf, desc = "LSP: " .. desc })
		end
	end

	map("definition", "gd", function() Snacks.picker.lsp_definitions() end, "Go to definition")
	map("references", "grr", function() Snacks.picker.lsp_references() end, "References")
	map("implementation", "gri", function() Snacks.picker.lsp_implementations() end, "Implementations")
	map("typeDefinition", "grt", function() Snacks.picker.lsp_type_definitions() end, "Type definition")
	map("prepareCallHierarchy", "<leader>ci", function() Snacks.picker.lsp_incoming_calls() end, "Incoming calls")
	map("prepareCallHierarchy", "<leader>co", function() Snacks.picker.lsp_outgoing_calls() end, "Outgoing calls")
	map("codeAction", "<leader>ca", code_action, "Code action", { "n", "x" })
	map("rename", "<leader>cr", vim.lsp.buf.rename, "Rename symbol")

	if client.name == "clangd" then
		vim.keymap.set("n", "<leader>ch", "<cmd>LspClangdSwitchSourceHeader<cr>", {
			buffer = event.buf,
			desc = "LSP: Switch header/source",
		})
	elseif client.name == "ruff" then
		-- Prefer Pyright for hover types and docstrings.
		client.server_capabilities.hoverProvider = false
	end
end

-- 3. Plugins
return {
	{
		"neovim/nvim-lspconfig",
		event = { "BufReadPre", "BufNewFile" },
		dependencies = {
			"saghen/blink.cmp",
			{ "b0o/SchemaStore.nvim", lazy = true },
			{ "mason-org/mason.nvim", cmd = "Mason", opts = {} },
			"mason-org/mason-lspconfig.nvim",
			{ "WhoIsSethDaniel/mason-tool-installer.nvim", opts = { ensure_installed = tools } },
		},
		config = function()
			vim.api.nvim_create_autocmd("LspAttach", {
				group = vim.api.nvim_create_augroup("lsp-attach", { clear = true }),
				callback = on_attach,
			})

			for name, config in pairs(servers) do
				vim.lsp.config(name, config)
			end
			local names = vim.tbl_keys(servers)
			-- Reuse available servers when their command can be checked.
			local missing = vim.tbl_filter(function(name)
				local cmd = vim.lsp.config[name].cmd
				return type(cmd) ~= "table" or not cmd[1] or vim.fn.executable(cmd[1]) == 0
			end, names)
			require("mason-lspconfig").setup({ ensure_installed = missing, automatic_enable = false })
			vim.lsp.enable(names)
		end,
	},

	{
		"stevearc/conform.nvim",
		event = "BufWritePre",
		cmd = "ConformInfo",
		keys = {
			{
				"<leader>cf",
				function() require("conform").format({ async = true }) end,
				mode = { "n", "x" },
				desc = "Format",
			},
		},
		opts = {
			default_format_opts = { lsp_format = "fallback" },
			format_on_save = function()
				if vim.g.autoformat ~= false then
					return { timeout_ms = 1000 }
				end
			end,
			formatters_by_ft = formatters,
		},
	},
}
