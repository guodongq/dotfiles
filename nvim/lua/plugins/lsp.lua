-- Language intelligence: LSP servers, formatters and Mason tooling (all in one place).
-- Add a new language in `servers` / `formatters` / `tools` below (e.g. uncomment `jdtls` with a JDK).

local web_formatter = { "biome", "prettier", stop_after_first = true }

local ts_inlay_hints = {
	inlayHints = {
		parameterNames = { enabled = "literals" },
		parameterTypes = { enabled = true },
		propertyDeclarationTypes = { enabled = true },
		functionLikeReturnTypes = { enabled = true },
	},
}

local function python_path(root)
	local prefixes = {
		root and (root .. "/.venv") or "",
		root and (root .. "/venv") or "",
		vim.env.VIRTUAL_ENV or "",
		vim.env.CONDA_PREFIX or "",
	}
	for _, prefix in ipairs(prefixes) do
		local bin = prefix .. "/bin/python"
		if prefix ~= "" and vim.fn.executable(bin) == 1 then
			return bin
		end
	end
end

-- 1. LSP servers (keyed by nvim-lspconfig name; inlay hints toggle via <leader>uh)
local servers = {
	clangd = { cmd = { "clangd", "--background-index", "--clang-tidy" } },
	copilot = {}, -- Next edit suggestions, see plugins/ai.lua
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
	-- jdtls = {}, -- Java: uncomment after installing a JDK
	marksman = {},
	pyright = {
		before_init = function(_, config)
			config.settings = config.settings or {}
			config.settings.python = config.settings.python or {}
			config.settings.python.pythonPath = config.settings.python.pythonPath or python_path(config.root_dir)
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
}

-- 2. Formatters by filetype (unlisted filetypes fall back to LSP; Biome requires biome.json)
local formatters = {
	c = { "clang_format" },
	cpp = { "clang_format" },
	go = { "goimports", "gofumpt" },
	javascript = web_formatter,
	javascriptreact = web_formatter,
	json = web_formatter,
	jsonc = web_formatter,
	markdown = { "prettier" },
	proto = { "buf" }, -- from Homebrew
	python = { "ruff_organize_imports", "ruff_format" },
	typescript = web_formatter,
	typescriptreact = web_formatter,
	yaml = { "prettier" },
}

-- Non-LSP Mason packages (servers above install automatically via mason-lspconfig).
local tools = { "biome", "clang-format", "gofumpt", "goimports", "prettier" }

local function pick(method, fallback)
	return function()
		if _G.Snacks and Snacks.picker and Snacks.picker[method] then
			Snacks.picker[method]()
		else
			fallback()
		end
	end
end

local function on_attach(event)
	local client = vim.lsp.get_client_by_id(event.data.client_id)
	if not client then
		return
	end

	-- Guard each mapping by server capability so Copilot never hijacks non-code files.
	local function map(method, key, action, desc, mode)
		if not method or client:supports_method("textDocument/" .. method, event.buf) then
			vim.keymap.set(mode or "n", key, action, { buffer = event.buf, desc = "LSP: " .. desc })
		end
	end

	local lsp = vim.lsp.buf
	map("definition", "gd", pick("lsp_definitions", lsp.definition), "Go to definition")
	map("references", "grr", pick("lsp_references", lsp.references), "References")
	map("implementation", "gri", pick("lsp_implementations", lsp.implementation), "Implementations")
	map("typeDefinition", "grt", pick("lsp_type_definitions", lsp.type_definition), "Type definition")
	map("prepareCallHierarchy", "<leader>ci", pick("lsp_incoming_calls", lsp.incoming_calls), "Incoming calls")
	map("prepareCallHierarchy", "<leader>co", pick("lsp_outgoing_calls", lsp.outgoing_calls), "Outgoing calls")
	map("codeAction", "<leader>ca", lsp.code_action, "Code action", { "n", "x" })
	map("rename", "<leader>cr", lsp.rename, "Rename symbol")

	if client.name == "clangd" then
		map(nil, "<leader>ch", "<cmd>LspClangdSwitchSourceHeader<cr>", "Switch source/header")
	elseif client.name == "ruff" then
		-- Prefer Pyright for hover types and docstrings.
		client.server_capabilities.hoverProvider = false
	end
end

-- 3. Plugins
return {
	-- LSP (lazy-loaded on first file so empty startup stays instant)
	{
		"neovim/nvim-lspconfig",
		event = { "BufReadPre", "BufNewFile" },
		cmd = { "LspInfo", "LspStart", "LspRestart" },
		dependencies = {
			-- Load first, so servers start with blink.cmp completion capabilities.
			"saghen/blink.cmp",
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
			-- Only enable servers declared above.
			require("mason-lspconfig").setup({ ensure_installed = names, automatic_enable = false })
			vim.lsp.enable(names)
		end,
	},

	-- Formatting (on save when vim.g.autoformat ~= false; toggle with <leader>uf)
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
			formatters = { biome = { require_cwd = true } },
		},
	},
}
