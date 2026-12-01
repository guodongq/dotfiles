-- Theme, file browsing, pickers, indent guides and key hints.

-- NERDTree-style explorer keys. Snacks' defaults: o opens externally, u refreshes.
local explorer_keys = {
	o = "confirm",
	u = "explorer_up",
	C = "explorer_focus",
	R = "explorer_update",
}

local function project_picker(source)
	return function() Snacks.picker[source]({ cwd = require("workspace").root() }) end
end

local function terminal()
	local current = vim.b.snacks_terminal
	local win = { position = "right" }
	if current then
		Snacks.terminal(current.cmd, { cwd = current.cwd, count = current.id, env = current.env, win = win })
	else
		Snacks.terminal(nil, { cwd = require("workspace").root(), win = win })
	end
end

return {
	-- Colorscheme
	{
		"dracula/vim",
		name = "dracula", -- the repository is named "vim"
		priority = 1000,
		config = function() vim.cmd.colorscheme("dracula") end,
	},

	-- One picker for files, search and diagnostics.
	{
		"folke/snacks.nvim",
		priority = 1000,
		lazy = false,
		opts = {
			explorer = { enabled = true },
			indent = { enabled = true },
			picker = {
				enabled = true,
				sources = { explorer = { win = { list = { keys = explorer_keys } } } },
			},
		},
		keys = {
			{
				"<leader>e",
				function() Snacks.explorer({ cwd = require("workspace").root() }) end,
				desc = "File explorer",
			},
			{ "<leader>sf", project_picker("files"), desc = "Find project files" },
			{ "<leader>sg", project_picker("grep"), desc = "Search project text" },
			{
				"<leader>sw",
				project_picker("grep_word"),
				mode = { "n", "x" },
				desc = "Search selection or word",
			},
			{ "<leader>sb", function() Snacks.picker.buffers() end, desc = "Find buffers" },
			{ "<leader>sh", function() Snacks.picker.help() end, desc = "Search help" },
			{ "<leader>sk", function() Snacks.picker.keymaps() end, desc = "Search keymaps" },
			{
				"<leader>sd",
				function() Snacks.picker.diagnostics({ filter = { cwd = false } }) end,
				desc = "Search diagnostics",
			},
			{ "<leader>ss", function() Snacks.picker.lsp_workspace_symbols() end, desc = "Find workspace symbols" },
			{ "<leader>gs", project_picker("git_status"), desc = "Git status and staging" },
			{ "<leader>gd", project_picker("git_diff"), desc = "Git diff" },
			{ "<leader>gl", project_picker("git_log_file"), desc = "Git file history" },
			{ "<leader>bd", function() Snacks.bufdelete() end, desc = "Close buffer" },
			{ "<c-/>", terminal, mode = { "n", "t" }, desc = "Toggle project terminal" },
			{ "<c-_>", terminal, mode = { "n", "t" }, desc = "Toggle project terminal" }, -- <c-/> in most terminals
		},
	},

	-- Key hints: press <leader> and wait
	{
		"folke/which-key.nvim",
		event = "VimEnter",
		opts = {
			spec = {
				{ "<leader>a", group = "AI", mode = { "n", "x" } },
				{ "<leader>b", group = "Buffers" },
				{ "<leader>d", group = "Debug" },
				{ "<leader>g", group = "Git" },
				{ "<leader>l", group = "LSP" },
				{ "<leader>s", group = "Search", mode = { "n", "x" } },
				{ "<leader>t", group = "Tasks" },
			},
		},
	},
}
