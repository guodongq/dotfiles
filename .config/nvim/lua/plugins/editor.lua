-- Editor: syntax, autopairs, Git diff, statusline and completion.
return {
	-- Treesitter: highlighting, code-block injections and folds (Nvim 0.12 provides an/in selection).
	{
		"nvim-treesitter/nvim-treesitter",
		branch = "main",
		lazy = false,
		build = ":TSUpdate",
		config = function()
			local treesitter = require("nvim-treesitter")
			vim.api.nvim_create_autocmd("FileType", {
				group = vim.api.nvim_create_augroup("treesitter-highlight", { clear = true }),
				callback = function(event)
					local lang = vim.treesitter.language.get_lang(event.match) or event.match
					if vim.treesitter.language.add(lang) then
						vim.treesitter.start(event.buf, lang)
					elseif vim.list_contains(treesitter.get_available(), lang) then
						local highlight = vim.schedule_wrap(function() pcall(vim.treesitter.start, event.buf, lang) end)
						treesitter.install(lang):await(highlight)
					end
				end,
			})
		end,
	},

	-- mini.nvim: autopairs, icons, Git diff gutter/overlay and statusline
	{
		"nvim-mini/mini.nvim",
		lazy = false,
		keys = {
			{ "<leader>gd", function() require("mini.diff").toggle_overlay(0) end, desc = "Toggle inline diff" },
		},
		config = function()
			require("mini.pairs").setup()
			require("mini.icons").setup()
			require("mini.icons").mock_nvim_web_devicons()
			require("mini.diff").setup()
			require("mini.statusline").setup()
		end,
	},

	-- Completion
	{
		"saghen/blink.cmp",
		version = "1.*",
		event = { "InsertEnter", "CmdlineEnter" },
		opts = {
			keymap = {
				["<CR>"] = { "accept", "fallback" },
				-- Snippet jump first, then Sidekick's next edit suggestion, then a literal <Tab>.
				["<Tab>"] = {
					"snippet_forward",
					function() return require("sidekick").nes_jump_or_apply() end,
					"fallback",
				},
			},
			completion = { documentation = { auto_show = true } },
			signature = { enabled = true },
		},
	},
}
