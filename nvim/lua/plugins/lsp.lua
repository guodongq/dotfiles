-- Language support: LSP, formatting and linting.

local web_filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" }

-- LSP servers, keyed by nvim-lspconfig name. Values are passed to vim.lsp.config().
local servers = {
	clangd = { cmd = { "clangd", "--background-index", "--clang-tidy" } },
	copilot = {}, -- next edit suggestions, see ai.lua
	eslint = { filetypes = web_filetypes, settings = { format = false } },
	gopls = {
		settings = {
			gopls = {
				staticcheck = true,
				gofumpt = true,
				usePlaceholders = true,
			},
		},
	},
	marksman = {}, -- Markdown links, outline and table of contents
	pyright = {
		before_init = function(_, config)
			local python = config.settings.python
			python.pythonPath = python.pythonPath or require("workspace").python(config.root_dir)
		end,
	},
	vtsls = { settings = { vtsls = { autoUseWorkspaceTsdk = true } } },
}

local function web_formatters(buf)
	local biome = vim.fs.root(buf, { { "biome.json", "biome.jsonc", ".biome.json", ".biome.jsonc" } })
	local prettier = biome and require("conform").get_formatter_info("prettier", buf).cwd
	-- A closer Prettier config can override Biome at the root of a monorepo.
	local formatter = biome and (not prettier or #biome >= #prettier) and "biome" or "prettier"
	return { formatter, lsp_format = "never" }
end

local formatters_by_ft = {
	c = { "clang_format" },
	cpp = { "clang_format" },
	go = { "goimports", "gofumpt" },
	markdown = { "prettier" },
	proto = { "buf" }, -- from Homebrew
	python = { "ruff_format" },
}
for _, ft in ipairs(web_filetypes) do
	formatters_by_ft[ft] = web_formatters
end

return {
	-- LSP
	{
		"neovim/nvim-lspconfig",
		dependencies = {
			-- Load first, so servers start with its completion capabilities.
			"saghen/blink.cmp",
			{ "mason-org/mason.nvim", opts = {} },
			"mason-org/mason-lspconfig.nvim",
			{
				"WhoIsSethDaniel/mason-tool-installer.nvim",
				opts = {
					ensure_installed = {
						"biome",
						"clang-format",
						{
							"codelldb",
							condition = function() return vim.fn.has("mac") == 0 and vim.fn.executable("lldb-dap") == 0 end,
						},
						"debugpy",
						{ "delve", condition = function() return vim.fn.executable("dlv") == 0 end },
						"js-debug-adapter",
						"prettier",
						"gofumpt",
						"goimports",
						"jupytext",
						"markdownlint",
						"ruff",
					},
				},
			},
		},
		config = function()
			vim.api.nvim_create_autocmd("LspAttach", {
				group = vim.api.nvim_create_augroup("lsp-attach", { clear = true }),
				callback = function(event)
					local client = vim.lsp.get_client_by_id(event.data.client_id)
					local buf = event.buf
					if not client then
						return
					end
					local function map(key, action, desc)
						vim.keymap.set("n", key, action, { buffer = buf, desc = "LSP: " .. desc })
					end
					if client:supports_method("textDocument/definition", buf) then
						map("gd", vim.lsp.buf.definition, "Go to definition")
					end
					if client:supports_method("textDocument/inlayHint", buf) then
						map("<leader>li", function()
							local filter = { bufnr = buf }
							vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled(filter), filter)
						end, "Toggle inlay hints")
					end
					if client.name == "clangd" then
						map("<leader>lh", "<cmd>LspClangdSwitchSourceHeader<cr>", "Switch source/header")
					end
				end,
			})

			for name, config in pairs(servers) do
				vim.lsp.config(name, config)
			end
			local server_names = vim.tbl_keys(servers)
			-- Only enable this list, not every server already installed in Mason.
			require("mason-lspconfig").setup({ ensure_installed = server_names, automatic_enable = false })
			vim.lsp.enable(server_names)
		end,
	},

	-- Formatting, also on save. Unlisted filetypes fall back to LSP.
	{
		"stevearc/conform.nvim",
		event = "BufWritePre",
		cmd = "ConformInfo",
		keys = {
			{ "<leader>f", function() require("conform").format({ async = true }) end, desc = "Format" },
		},
		opts = {
			default_format_opts = { lsp_format = "fallback" },
			format_on_save = true,
			formatters_by_ft = formatters_by_ft,
		},
	},

	-- Linting on open and save
	{
		"mfussenegger/nvim-lint",
		event = { "BufReadPost", "BufNewFile" },
		config = function()
			local lint = require("lint")
			lint.linters_by_ft = {
				markdown = { "markdownlint" },
				python = { "ruff" },
			}
			vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost" }, {
				group = vim.api.nvim_create_augroup("nvim-lint", { clear = true }),
				-- try_lint expects linter names, not the autocmd event table.
				callback = function() lint.try_lint() end,
			})
		end,
	},
}
