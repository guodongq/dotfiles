-- Language intelligence: LSP servers, formatters and Mason tooling (all in one place).
-- Add a new language in `servers` / `formatters` below; install missing tools via Homebrew or `:Mason`.

local ts_inlay_hints = {
	inlayHints = {
		parameterNames = { enabled = "literals" },
		parameterTypes = { enabled = true },
		propertyDeclarationTypes = { enabled = true },
		functionLikeReturnTypes = { enabled = true },
	},
}

-- 1. LSP servers (keyed by nvim-lspconfig name; inlay hints toggle via <leader>uh)
local servers = {
	bashls = {},
	buf_ls = {},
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
	jsonls = {},
	lua_ls = {
		settings = {
			Lua = {
				workspace = { checkThirdParty = false },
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
	},
	ruff = {}, -- Live Python lint diagnostics and code actions
	vtsls = {
		settings = {
			vtsls = { autoUseWorkspaceTsdk = true },
			typescript = ts_inlay_hints,
			javascript = ts_inlay_hints,
		},
	},
	yamlls = {},
}

-- 2. Formatters by filetype (unlisted filetypes fall back to LSP)
local formatters = {
	bash = { "shfmt" },
	go = { "goimports", "gofumpt" },
	javascript = { "prettier" },
	javascriptreact = { "prettier" },
	json = { "prettier" },
	jsonc = { "prettier" },
	lua = { "stylua" },
	markdown = { "prettier" },
	proto = { "buf" },
	python = { "ruff_organize_imports", "ruff_format" },
	sh = { "shfmt" },
	typescript = { "prettier" },
	typescriptreact = { "prettier" },
	yaml = { "prettier" },
}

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
	map("declaration", "gD", function() Snacks.picker.lsp_declarations() end, "Go to declaration")
	map("documentSymbol", "gO", function() Snacks.picker.lsp_symbols() end, "Document symbols")
	map("references", "grr", function() Snacks.picker.lsp_references() end, "References")
	map("implementation", "gri", function() Snacks.picker.lsp_implementations() end, "Implementations")
	map("typeDefinition", "grt", function() Snacks.picker.lsp_type_definitions() end, "Type definition")
	map("codeAction", "<leader>ca", vim.lsp.buf.code_action, "Code action", { "n", "x" })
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
			-- System tools in PATH take precedence; Mason binaries act as fallback.
			{ "mason-org/mason.nvim", cmd = "Mason", opts = { PATH = "append" } },
		},
		config = function()
			vim.api.nvim_create_autocmd("LspAttach", {
				group = vim.api.nvim_create_augroup("lsp-attach", { clear = true }),
				callback = on_attach,
			})

			for name, config in pairs(servers) do
				vim.lsp.config(name, config)
			end
			vim.lsp.enable(vim.tbl_keys(servers))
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
