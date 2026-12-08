-- UI: theme, Snacks (explorer, pickers, terminal, Git, toggles) and key hints.
-- A project is Neovim's working directory: start nvim in the project root, or switch via <leader>sp.

-- NERDTree-style explorer keys (Snacks defaults: o opens externally, u refreshes).
local explorer_keys = { o = "confirm", u = "explorer_up", C = "explorer_focus", R = "explorer_update" }
local function terminal()
	Snacks.terminal(nil, {
		win = {
			position = "right",
			keys = { nav_left = { "<C-h>", "<C-\\><C-n><C-w>h", mode = "t", desc = "Focus left window" } },
		},
	})
end

local function run_code()
	local ft, file, name = vim.bo.filetype, vim.fn.expand("%"), vim.fn.expand("%:t")
	local cmd
	if ft == "go" then
		if name:match("_test%.go$") then
			local dir = vim.fn.expand("%:.:h")
			local pkg = (dir == "." or vim.startswith(dir, "/")) and dir or ("./" .. dir)
			cmd = { "go", "test", "-v", pkg }
		else
			cmd = { "go", "run", file }
		end
	elseif ft == "python" then
		local venv = vim.fs.find(".venv", { path = vim.fn.expand("%:p:h"), upward = true, type = "directory" })[1]
		local is_test = name:match("^test_.*%.py$") or name:match("_test%.py$")
		local bin = is_test and "pytest" or "python"
		local exe = venv and vim.fs.joinpath(venv, "bin", bin)
		cmd = { (exe and vim.fn.executable(exe) == 1) and exe or (is_test and "pytest" or "python3"), file }
	elseif vim.list_contains({ "javascript", "javascriptreact", "typescript", "typescriptreact" }, ft) then
		cmd = (name:match("%.test%.") or name:match("%.spec%.")) and { "npm", "test" } or { "node", file }
	else
		return Snacks.notify.warn("No runner for " .. (ft ~= "" and ft or "this buffer"))
	end
	Snacks.terminal.open(cmd, { interactive = false, auto_close = false, win = { position = "right" } })
end

return {
	-- Modern Lua Dracula colorscheme (Treesitter, LSP semantic tokens, Blink, Snacks)
	{
		"Mofiqul/dracula.nvim",
		lazy = false,
		priority = 1000,
		config = function()
			require("dracula").setup({
				overrides = function(colors)
					return {
						MiniStatuslineDevinfo = { bg = colors.selection, fg = colors.fg },
						MiniStatuslineFilename = { bg = colors.menu, fg = colors.fg },
						MiniStatuslineFileinfo = { bg = colors.selection, fg = colors.fg },
						StatusLineDiagError = { bg = colors.menu, fg = colors.red, bold = true },
						StatusLineDiagWarn = { bg = colors.menu, fg = colors.yellow, bold = true },
						StatusLineDiagInfo = { bg = colors.menu, fg = colors.cyan },
						StatusLineDiagHint = { bg = colors.menu, fg = colors.purple },
					}
				end,
			})
			vim.cmd.colorscheme("dracula")
		end,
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
				actions = {
					sidekick_send = function(...) return require("sidekick.cli.picker.snacks").send(...) end,
				},
				win = {
					input = {
						keys = { ["<a-a>"] = { "sidekick_send", mode = { "n", "i" } } },
					},
				},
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
			{ "<leader>bl", function() Snacks.picker.buffers() end, desc = "List buffers" },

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

			-- Code & Git
			{ "<leader>cs", function() Snacks.picker.lsp_symbols() end, desc = "Document symbols" },
			{ "<leader>cS", function() Snacks.picker.lsp_workspace_symbols() end, desc = "Workspace symbols" },
			{ "<leader>cd", function() Snacks.picker.diagnostics() end, desc = "Diagnostics" },
			{ "<leader>cD", function() Snacks.picker.diagnostics_buffer() end, desc = "Buffer diagnostics" },
			{ "<leader>ct", run_code, desc = "Run file or test" },
			{ "<leader>gb", function() Snacks.git.blame_line() end, desc = "Git blame line" },
			{ "<leader>gg", function() Snacks.lazygit() end, desc = "Lazygit" },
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
				{ "<leader>g", group = "Git", mode = { "n", "x" } },
				{ "<leader>s", group = "Search", mode = { "n", "x" } },
				{ "<leader>u", group = "UI & Toggles" },
			},
		},
	},
}
