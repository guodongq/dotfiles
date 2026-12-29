-- UI: theme, Snacks (explorer, pickers, terminal, toggles) and key hints.
-- A project is Neovim's working directory: start nvim in the project root, or switch via <leader>sp.

-- NERDTree-style explorer keys (Snacks defaults: o opens externally, u refreshes).
local explorer_keys = { o = "confirm", u = "explorer_up", C = "explorer_focus", R = "explorer_update" }
local function terminal() Snacks.terminal(nil, { win = { position = "float", border = true } }) end

return {
	-- Modern Lua Tokyo Night colorscheme
	{
		"folke/tokyonight.nvim",
		lazy = false,
		priority = 1000,
		opts = {
			style = "night",
			on_highlights = function(hl, colors) hl.WinSeparator = { fg = colors.bg_highlight } end,
		},
		config = function(_, opts)
			require("tokyonight").setup(opts)
			vim.cmd.colorscheme("tokyonight-night")
		end,
	},

	-- Explorer, pickers, terminal and toggles
	{
		"folke/snacks.nvim",
		priority = 1000,
		lazy = false,
		opts = {
			bigfile = { enabled = true },
			explorer = { enabled = true },
			indent = { enabled = true },
			input = { enabled = true },
			notifier = { enabled = true },
			picker = {
				enabled = true,
				sources = {
					files = { hidden = true },
					grep = { hidden = true },
					explorer = { hidden = true, win = { list = { keys = explorer_keys } } },
				},
			},
			quickfile = { enabled = true },
			words = { enabled = true },
		},
		config = function(_, opts)
			local snacks = require("snacks")
			snacks.setup(opts)
			snacks.toggle
				.new({
					id = "autoformat",
					name = "Autoformat on Save",
					get = function() return vim.g.autoformat ~= false end,
					set = function(state) vim.g.autoformat = state end,
				})
				:map("<leader>uf")
			snacks.toggle.inlay_hints():map("<leader>uh")
			snacks.toggle
				.new({
					id = "inline_completion",
					name = "Inline Completion",
					get = function() return vim.lsp.inline_completion.is_enabled() end,
					set = function(state) vim.lsp.inline_completion.enable(state) end,
				})
				:map("<leader>ui")
			snacks.toggle.option("spell", { name = "Spelling" }):map("<leader>us")
			snacks.toggle.zoom():map("<leader>uz")
		end,
		keys = {
			-- Top-level entrypoints
			{ "<leader><space>", function() Snacks.picker.files() end, desc = "Find files" },
			{ "<leader>/", function() Snacks.picker.grep() end, desc = "Search text (grep)" },
			{ "<leader>,", function() Snacks.picker.buffers() end, desc = "Switch buffer" },
			{ "<leader>e", function() Snacks.explorer() end, desc = "File explorer" },
			{ "<c-/>", terminal, mode = { "n", "t" }, desc = "Toggle terminal" },
			{ "]]", function() Snacks.words.jump(vim.v.count1) end, desc = "Next reference" },
			{ "[[", function() Snacks.words.jump(-vim.v.count1) end, desc = "Previous reference" },

			-- Buffers
			{ "<leader>bd", function() Snacks.bufdelete() end, desc = "Close buffer" },
			{ "<leader>bo", function() Snacks.bufdelete.other() end, desc = "Close other buffers" },

			-- Search
			{
				"<leader>sw",
				function() Snacks.picker.grep_word() end,
				mode = { "n", "x" },
				desc = "Search selection or word",
			},
			{ "<leader>sr", function() Snacks.picker.recent({ filter = { cwd = true } }) end, desc = "Recent files" },
			{ "<leader>sR", function() Snacks.picker.resume() end, desc = "Resume picker" },
			{ "<leader>sp", function() Snacks.picker.projects() end, desc = "Switch project" },
			{ "<leader>sq", function() Snacks.picker.qflist() end, desc = "Quickfix list" },
			{ "<leader>sj", function() Snacks.picker.jumps() end, desc = "Jump list" },

			-- Code
			{ "<leader>cS", function() Snacks.picker.lsp_workspace_symbols() end, desc = "Workspace symbols" },
			{ "<leader>cd", function() Snacks.picker.diagnostics() end, desc = "Diagnostics" },
			{ "<leader>cD", function() Snacks.picker.diagnostics_buffer() end, desc = "Buffer diagnostics" },
		},
	},

	-- Key hints: press <Space> and wait
	{
		"folke/which-key.nvim",
		event = "VeryLazy",
		opts = {
			spec = {
				{ "<leader>a", group = "AI", mode = { "n", "x" } },
				{ "<leader>b", group = "Buffers" },
				{ "<leader>c", group = "Code", mode = { "n", "x" } },
				{ "<leader>s", group = "Search", mode = { "n", "x" } },
				{ "<leader>u", group = "UI & Toggles" },
			},
		},
	},
}
