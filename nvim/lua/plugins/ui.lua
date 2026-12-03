-- UI: theme, Snacks (explorer, pickers, terminal, Git, toggles), sessions and key hints.
-- A project is Neovim's working directory: start nvim in the project root, or switch via <leader>fp.

-- NERDTree-style explorer keys (Snacks defaults: o opens externally, u refreshes).
local explorer_keys = {
	o = "confirm",
	u = "explorer_up",
	C = "explorer_focus",
	R = "explorer_update",
}

local function terminal() Snacks.terminal(nil, { win = { position = "right" } }) end

return {
	-- Modern Lua Dracula colorscheme (Treesitter, LSP semantic tokens, Blink, Snacks)
	{
		"Mofiqul/dracula.nvim",
		lazy = false,
		priority = 1000,
		config = function() vim.cmd.colorscheme("dracula") end,
	},

	-- Explorer, pickers, terminal, Git, notifications and toggles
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
				sources = { explorer = { win = { list = { keys = explorer_keys } } } },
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
			snacks.toggle.diagnostics():map("<leader>ud")
			snacks.toggle.option("wrap", { name = "Wrap" }):map("<leader>uw")
		end,
		keys = {
			-- Top-level high-frequency entrypoints
			{ "<leader><space>", function() Snacks.picker.files() end, desc = "Find files" },
			{ "<leader>/", function() Snacks.picker.grep() end, desc = "Search text (grep)" },
			{ "<leader>,", function() Snacks.picker.buffers() end, desc = "Switch buffer" },
			{ "<leader>e", function() Snacks.explorer() end, desc = "File explorer" },
			{ "<leader>bd", function() Snacks.bufdelete() end, desc = "Close buffer" },
			{ "<c-/>", terminal, mode = { "n", "t" }, desc = "Toggle terminal" },
			{ "<c-_>", terminal, mode = { "n", "t" }, desc = "Toggle terminal" }, -- <c-/> in most terminals
			{ "]]", function() Snacks.words.jump(vim.v.count1) end, desc = "Next reference" },
			{ "[[", function() Snacks.words.jump(-vim.v.count1) end, desc = "Previous reference" },

			-- Find & project
			{ "<leader>f/", function() Snacks.picker.lines() end, desc = "Search current buffer" },
			{
				"<leader>fw",
				function() Snacks.picker.grep_word() end,
				mode = { "n", "x" },
				desc = "Search selection or word",
			},
			{ "<leader>fr", function() Snacks.picker.recent({ filter = { cwd = true } }) end, desc = "Recent files" },
			{ "<leader>fp", function() Snacks.picker.projects() end, desc = "Switch project" },
			{ "<leader>fh", function() Snacks.picker.help() end, desc = "Search help" },

			-- Code & diagnostics
			{ "<leader>cs", function() Snacks.picker.lsp_symbols() end, desc = "Document symbols" },
			{ "<leader>cS", function() Snacks.picker.lsp_workspace_symbols() end, desc = "Workspace symbols" },
			{ "<leader>cd", function() Snacks.picker.diagnostics() end, desc = "Diagnostics" },
			{ "<leader>cR", function() Snacks.rename.rename_file() end, desc = "Rename file" },

			-- Git
			{ "<leader>gg", function() Snacks.lazygit() end, desc = "Lazygit" },
			{ "<leader>gS", function() Snacks.picker.git_status() end, desc = "Git status" },
			{ "<leader>gb", function() Snacks.git.blame_line() end, desc = "Git blame line" },
			{ "<leader>gl", function() Snacks.picker.git_log_file() end, desc = "Git file history" },

			-- UI & notifications
			{ "<leader>un", function() Snacks.notifier.show_history() end, desc = "Notification history" },
		},
	},

	-- Project sessions (automatically invoked by Snacks.picker.projects)
	{
		"folke/persistence.nvim",
		event = "BufReadPre",
		opts = {},
		keys = {
			{ "<leader>fs", function() require("persistence").load() end, desc = "Restore project session" },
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
				{ "<leader>f", group = "Find & Project", mode = { "n", "x" } },
				{ "<leader>g", group = "Git", mode = { "n", "x" } },
				{ "<leader>s", group = "Search & Replace", mode = { "n", "x" } },
				{ "<leader>u", group = "UI & Toggles" },
			},
		},
	},
}
