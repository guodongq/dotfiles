-- UI: theme, Snacks (explorer, pickers, terminal, Git, toggles) and key hints.
-- A project is Neovim's working directory: start nvim in the project root, or switch via <leader>sp.

-- NERDTree-style explorer keys (Snacks defaults: o opens externally, u refreshes).
local explorer_keys = { o = "confirm", u = "explorer_up", C = "explorer_focus", R = "explorer_update" }
local function terminal() Snacks.terminal(nil, { win = { position = "float", border = true } }) end

local run_term

local function find_python_bin(bin)
	local dir = vim.fn.expand("%:p:h")
	local venv = vim.fs.find({ ".venv", "venv" }, {
		path = dir,
		upward = true,
		stop = vim.uv.os_homedir(),
		type = "directory",
	})[1]
	local exe = venv and vim.fs.joinpath(venv, "bin", bin)
	if exe and vim.fn.executable(exe) == 1 then
		return exe
	end
	if vim.env.VIRTUAL_ENV then
		exe = vim.fs.joinpath(vim.env.VIRTUAL_ENV, "bin", bin)
		if vim.fn.executable(exe) == 1 then
			return exe
		end
	end
	return bin == "python" and "python3" or bin
end

local function run_code()
	local ft, file, name = vim.bo.filetype, vim.fn.expand("%"), vim.fn.expand("%:t")
	if file == "" then
		return Snacks.notify.warn("Save buffer before running")
	end
	if vim.bo.modified then
		vim.cmd("silent! update")
	end
	local cmd
	if ft == "go" then
		local dir = vim.fn.expand("%:.:h")
		local pkg = (dir == "." or vim.startswith(dir, "/")) and dir or ("./" .. dir)
		if name:match("_test%.go$") then
			cmd = { "go", "test", "-v", pkg }
		else
			cmd = vim.fs.root(vim.fn.expand("%:p"), "go.mod") and { "go", "run", pkg } or { "go", "run", file }
		end
	elseif ft == "python" then
		local is_test = name:match("^test_.*%.py$") or name:match("_test%.py$")
		cmd = { find_python_bin(is_test and "pytest" or "python"), file }
	elseif vim.list_contains({ "javascript", "javascriptreact", "typescript", "typescriptreact" }, ft) then
		if name:match("%.test%.") or name:match("%.spec%.") then
			cmd = { "npm", "test", "--", file }
		elseif ft == "javascriptreact" or ft == "typescriptreact" then
			cmd = { vim.fn.executable("tsx") == 1 and "tsx" or "node", file }
		else
			cmd = { "node", file }
		end
	elseif ft == "c" or ft == "cpp" then
		if vim.list_contains({ "h", "hh", "hpp", "hxx" }, vim.fn.expand("%:e"):lower()) then
			return Snacks.notify.warn("Cannot run header file: " .. name)
		end
		local cc = ft == "cpp" and "c++" or "cc"
		if vim.fn.executable(cc) == 0 then
			return Snacks.notify.warn("Executable not found: " .. cc)
		end
		local std = ft == "cpp" and "-std=c++20" or "-std=c17"
		cmd = {
			"sh",
			"-c",
			'out=$(mktemp "${TMPDIR:-/tmp}/nvim-run.XXXXXX") && trap \'rm -f "$out"\' EXIT && "$1" "$2" -Wall "$3" -o "$out" && "$out"',
			"_",
			cc,
			std,
			vim.fn.expand("%:p"),
		}
	else
		return Snacks.notify.warn("No runner for " .. (ft ~= "" and ft or "this buffer"))
	end
	if vim.fn.executable(cmd[1]) == 0 then
		return Snacks.notify.warn("Executable not found: " .. cmd[1])
	end
	if run_term and run_term:valid() then
		run_term:close()
	end
	run_term = Snacks.terminal.open(cmd, { interactive = false, auto_close = false, win = { position = "right" } })
end

return {
	-- Modern Lua Tokyo Night colorscheme (native Snacks, Flash, Which-Key, Blink, Mini support)
	{
		"folke/tokyonight.nvim",
		lazy = false,
		priority = 1000,
		opts = {
			style = "night",
			on_highlights = function(hl, colors)
				hl.WinSeparator = { fg = colors.bg_highlight }
				hl.StatusLineDiagError = { bg = colors.bg_highlight, fg = colors.error, bold = true }
				hl.StatusLineDiagWarn = { bg = colors.bg_highlight, fg = colors.warning, bold = true }
				hl.StatusLineDiagInfo = { bg = colors.bg_highlight, fg = colors.info }
				hl.StatusLineDiagHint = { bg = colors.bg_highlight, fg = colors.hint }
			end,
		},
		config = function(_, opts)
			require("tokyonight").setup(opts)
			vim.cmd.colorscheme("tokyonight-night")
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
			snacks.toggle
				.new({
					id = "inline_completion",
					name = "Inline Completion",
					get = function() return vim.lsp.inline_completion.is_enabled() end,
					set = function(state) vim.lsp.inline_completion.enable(state) end,
				})
				:map("<leader>ui")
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
			{ "<leader>sq", function() Snacks.picker.qflist() end, desc = "Quickfix list" },
			{ "<leader>sj", function() Snacks.picker.jumps() end, desc = "Jump list" },

			-- Code & Git
			{ "<leader>cs", function() Snacks.picker.lsp_symbols() end, desc = "Document symbols" },
			{ "<leader>cS", function() Snacks.picker.lsp_workspace_symbols() end, desc = "Workspace symbols" },
			{ "<leader>cd", function() Snacks.picker.diagnostics() end, desc = "Diagnostics" },
			{ "<leader>cD", function() Snacks.picker.diagnostics_buffer() end, desc = "Buffer diagnostics" },
			{ "<leader>ct", run_code, desc = "Run file or test" },
			{ "<leader>gb", function() Snacks.git.blame_line() end, desc = "Git blame line" },
			{ "<leader>gs", function() Snacks.picker.git_status() end, desc = "Git status" },
			{ "<leader>gh", function() Snacks.picker.git_log_file() end, desc = "Git file history" },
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
