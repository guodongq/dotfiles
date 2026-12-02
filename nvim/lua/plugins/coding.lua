-- Coding ergonomics: syntax, textobjects, surround, flash motion, search/replace and completion.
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

	-- mini.nvim: textobjects, surround (gs*), autopairs, icons, Git diff gutter/overlay and statusline
	{
		"nvim-mini/mini.nvim",
		lazy = false,
		keys = {
			{ "<leader>gd", function() require("mini.diff").toggle_overlay(0) end, desc = "Toggle inline diff" },
		},
		config = function()
			require("mini.ai").setup({ n_lines = 500 })
			-- Use gs* prefix so s / S stay conflict-free for flash.nvim.
			require("mini.surround").setup({
				mappings = {
					add = "gsa",
					delete = "gsd",
					find = "gsf",
					find_left = "gsF",
					highlight = "gsh",
					replace = "gsr",
					update_n_lines = "gsn",
				},
			})
			require("mini.pairs").setup()
			require("mini.icons").setup()
			require("mini.icons").mock_nvim_web_devicons()
			require("mini.diff").setup()
			require("mini.statusline").setup()
		end,
	},

	-- 2-key jump anywhere on screen and Treesitter node selection
	{
		"folke/flash.nvim",
		event = "VeryLazy",
		opts = {},
		keys = {
			{ "s", function() require("flash").jump() end, mode = { "n", "x", "o" }, desc = "Flash jump" },
			{ "S", function() require("flash").treesitter() end, mode = { "n", "x", "o" }, desc = "Flash Treesitter" },
			{ "r", function() require("flash").remote() end, mode = "o", desc = "Remote Flash" },
		},
	},

	-- Multi-file search and replace (like VS Code Cmd+Shift+H)
	{
		"MagicDuck/grug-far.nvim",
		cmd = "GrugFar",
		opts = {},
		keys = {
			{ "<leader>sr", function() require("grug-far").open() end, desc = "Search and replace" },
			{
				"<leader>sr",
				function() require("grug-far").with_visual_selection() end,
				mode = "x",
				desc = "Search and replace selection",
			},
		},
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
