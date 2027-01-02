-- Editor: syntax, textobjects, surround, autopairs, statusline and completion.
return {
	-- Treesitter: highlighting, indentation and folds (Nvim 0.12 provides an/in selection).
	{
		"nvim-treesitter/nvim-treesitter",
		branch = "main",
		lazy = false,
		build = ":TSUpdate",
		config = function()
			local treesitter = require("nvim-treesitter")
			local function enable_treesitter(buf, lang)
				if not vim.api.nvim_buf_is_valid(buf) then
					return
				end
				if pcall(vim.treesitter.start, buf, lang) and vim.treesitter.query.get(lang, "indents") then
					vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
				end
			end
			vim.api.nvim_create_autocmd("FileType", {
				group = vim.api.nvim_create_augroup("treesitter-highlight", { clear = true }),
				callback = function(event)
					local lang = vim.treesitter.language.get_lang(event.match) or event.match
					if vim.treesitter.language.add(lang) then
						enable_treesitter(event.buf, lang)
					elseif vim.list_contains(treesitter.get_available(), lang) then
						treesitter
							.install(lang)
							:await(vim.schedule_wrap(function() enable_treesitter(event.buf, lang) end))
					end
				end,
			})
		end,
	},

	-- mini.nvim: textobjects, surround (sa/sd/sr), autopairs, icons, Git gutter/branch and statusline
	{
		"nvim-mini/mini.nvim",
		lazy = false,
		config = function()
			require("mini.ai").setup()
			require("mini.surround").setup()
			require("mini.pairs").setup()
			require("mini.icons").setup()
			require("mini.icons").mock_nvim_web_devicons()
			require("mini.git").setup()
			require("mini.diff").setup()
			require("mini.statusline").setup()
		end,
	},

	-- Inline Markdown rendering (off by default to preserve raw syntax; toggle via <leader>um)
	{
		"MeanderingProgrammer/render-markdown.nvim",
		ft = "markdown",
		dependencies = { "nvim-treesitter/nvim-treesitter", "nvim-mini/mini.nvim" },
		opts = { enabled = false },
		config = function(_, opts)
			local rm = require("render-markdown")
			rm.setup(opts)
			Snacks.toggle
				.new({
					id = "render_markdown",
					name = "Markdown Rendering",
					get = function() return rm.get() end,
					set = function(state) rm.set(state) end,
				})
				:map("<leader>um")
		end,
	},

	-- Browser Markdown preview (renders Mermaid, KaTeX, GFM with synced scroll; toggle via <leader>cp)
	{
		"iamcco/markdown-preview.nvim",
		cmd = { "MarkdownPreviewToggle", "MarkdownPreview", "MarkdownPreviewStop" },
		ft = { "markdown" },
		build = function(plugin)
			vim.opt.rtp:prepend(plugin.dir)
			vim.fn["mkdp#util#install_sync"](true)
		end,
		init = function() vim.g.mkdp_filetypes = { "markdown" } end,
		keys = {
			{ "<leader>cp", "<cmd>MarkdownPreviewToggle<cr>", ft = "markdown", desc = "Markdown preview" },
		},
	},

	-- Project-wide search and replace
	{
		"MagicDuck/grug-far.nvim",
		cmd = "GrugFar",
		keys = {
			{ "<leader>ss", function() require("grug-far").open({ transient = true }) end, desc = "Search & replace" },
			{
				"<leader>ss",
				function() require("grug-far").with_visual_selection({ transient = true }) end,
				mode = "x",
				desc = "Search & replace selection",
			},
		},
		opts = {},
	},

	-- Completion
	{
		"saghen/blink.cmp",
		version = "1.*",
		event = { "InsertEnter", "CmdlineEnter" },
		opts = {
			keymap = {
				["<CR>"] = { "accept", "fallback" },
				-- Snippet jump, Sidekick NES, native inline completion, then a literal <Tab>.
				["<Tab>"] = {
					"snippet_forward",
					function() return require("sidekick").nes_jump_or_apply() end,
					function() return vim.lsp.inline_completion.get() end,
					"fallback",
				},
			},
			sources = {
				default = { "lsp", "path", "snippets", "buffer" },
			},
			completion = {
				list = { selection = { preselect = false, auto_insert = false } },
				documentation = { auto_show = true, auto_show_delay_ms = 200 },
			},
			signature = { enabled = true },
		},
	},
}
