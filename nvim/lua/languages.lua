-- Single source of truth for language tooling: LSP servers, formatters and Mason packages.
-- Add a new language here (e.g. uncomment `jdtls` once a JDK is installed).

local M = {}

local web_filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" }
local web_formatter = { "biome", "prettier", stop_after_first = true }

function M.python_path(root)
	local candidates = {
		root and (root .. "/.venv/bin/python") or "",
		root and (root .. "/venv/bin/python") or "",
		(vim.env.VIRTUAL_ENV or "") .. "/bin/python",
		(vim.env.CONDA_PREFIX or "") .. "/bin/python",
	}
	for _, bin in ipairs(candidates) do
		if bin ~= "" and bin ~= "/bin/python" and vim.fn.executable(bin) == 1 then
			return bin
		end
	end
end

local ts_inlay_hints = {
	inlayHints = {
		parameterNames = { enabled = "literals" },
		parameterTypes = { enabled = true },
		propertyDeclarationTypes = { enabled = true },
		functionLikeReturnTypes = { enabled = true },
	},
}

-- LSP servers, keyed by nvim-lspconfig name. Inlay hints stay off until toggled via <leader>uh.
M.servers = {
	clangd = { cmd = { "clangd", "--background-index", "--clang-tidy" } },
	copilot = {}, -- Next edit suggestions, see plugins/ai.lua
	eslint = { filetypes = web_filetypes, settings = { format = false } },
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
	-- jdtls = {}, -- Java: uncomment after installing a JDK (and add "java-debug-adapter" to tools)
	marksman = {},
	pyright = {
		before_init = function(_, config)
			config.settings = config.settings or {}
			config.settings.python = config.settings.python or {}
			config.settings.python.pythonPath = config.settings.python.pythonPath or M.python_path(config.root_dir)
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

-- Formatters by filetype (unlisted filetypes fall back to LSP).
-- Web/JSON use Biome only when the project has a biome.json, otherwise Prettier.
M.formatters = {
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

-- Non-LSP Mason packages (formatters and debug adapters). Servers install from M.servers.
M.tools = {
	"biome",
	"clang-format",
	"codelldb",
	"debugpy",
	"delve",
	"gofumpt",
	"goimports",
	"js-debug-adapter",
	"prettier",
}

return M
