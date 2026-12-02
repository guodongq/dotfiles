-- Language intelligence: LSP and formatting, driven by lua/languages.lua.
local lang = require("languages")

local function pick(method, fallback)
	return function()
		if _G.Snacks and Snacks.picker and Snacks.picker[method] then
			Snacks.picker[method]()
		else
			fallback()
		end
	end
end

return {
	-- LSP (lazy-loaded on first file so empty/dashboard startup stays instant)
	{
		"neovim/nvim-lspconfig",
		event = { "BufReadPre", "BufNewFile" },
		cmd = { "LspInfo", "LspStart", "LspRestart" },
		dependencies = {
			-- Load first, so servers start with blink.cmp completion capabilities.
			"saghen/blink.cmp",
			{ "mason-org/mason.nvim", cmd = "Mason", opts = {} },
			"mason-org/mason-lspconfig.nvim",
			{ "WhoIsSethDaniel/mason-tool-installer.nvim", opts = { ensure_installed = lang.tools } },
		},
		config = function()
			vim.api.nvim_create_autocmd("LspAttach", {
				group = vim.api.nvim_create_augroup("lsp-attach", { clear = true }),
				callback = function(event)
					local client = vim.lsp.get_client_by_id(event.data.client_id)
					if not client then
						return
					end
					local function map(key, action, desc, mode)
						vim.keymap.set(mode or "n", key, action, { buffer = event.buf, desc = "LSP: " .. desc })
					end

					-- Guard each mapping by server capability so Copilot never hijacks non-code files.
					if client:supports_method("textDocument/definition", event.buf) then
						map("gd", pick("lsp_definitions", vim.lsp.buf.definition), "Go to definition")
					end
					if client:supports_method("textDocument/references", event.buf) then
						map("grr", pick("lsp_references", vim.lsp.buf.references), "References")
					end
					if client:supports_method("textDocument/implementation", event.buf) then
						map("gri", pick("lsp_implementations", vim.lsp.buf.implementation), "Implementations")
					end
					if client:supports_method("textDocument/typeDefinition", event.buf) then
						map("grt", pick("lsp_type_definitions", vim.lsp.buf.type_definition), "Type definition")
					end
					if client:supports_method("textDocument/prepareCallHierarchy", event.buf) then
						map("<leader>ci", pick("lsp_incoming_calls", vim.lsp.buf.incoming_calls), "Incoming calls")
						map("<leader>co", pick("lsp_outgoing_calls", vim.lsp.buf.outgoing_calls), "Outgoing calls")
					end
					if client:supports_method("textDocument/codeAction", event.buf) then
						map("<leader>ca", vim.lsp.buf.code_action, "Code action", { "n", "x" })
					end
					if client:supports_method("textDocument/rename", event.buf) then
						map("<leader>cr", vim.lsp.buf.rename, "Rename symbol")
					end

					if client.name == "clangd" then
						map("<leader>ch", "<cmd>LspClangdSwitchSourceHeader<cr>", "Switch source/header")
					elseif client.name == "ruff" then
						-- Prefer Pyright for hover types and docstrings.
						client.server_capabilities.hoverProvider = false
					end
				end,
			})

			for name, config in pairs(lang.servers) do
				vim.lsp.config(name, config)
			end
			local names = vim.tbl_keys(lang.servers)
			-- Only enable servers declared in languages.lua.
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
				if vim.g.autoformat == false then
					return
				end
				return { timeout_ms = 1000 }
			end,
			formatters_by_ft = lang.formatters,
			formatters = { biome = { require_cwd = true } },
		},
	},
}
