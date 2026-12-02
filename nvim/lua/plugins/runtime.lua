-- Project tasks (overseer.nvim) and debugging (nvim-dap), both running in Neovim's cwd.
-- Makefile targets, .vscode/tasks.json and .vscode/launch.json are supported automatically.

local lang = require("languages")

-- ---------------------------------------------------------------------------
-- Project tasks
-- ---------------------------------------------------------------------------
local errorformat = table.concat({
	"%f(%l\\,%c): %m",
	"%f:%l:%c - %m",
	"%f:%l:%c: %m",
	"%f:%l: %m",
	"%-G%.%#",
}, ",")

local lockfiles = {
	{ "pnpm-lock.yaml", "pnpm" },
	{ "yarn.lock", "yarn" },
	{ "bun.lock", "bun" },
	{ "bun.lockb", "bun" },
}

local function path_exists(dir, name) return vim.uv.fs_stat(vim.fs.joinpath(dir, name)) ~= nil end

local function js_package_manager(cwd)
	for _, lock in ipairs(lockfiles) do
		if path_exists(cwd, lock[1]) then
			return lock[2]
		end
	end
	return "npm"
end

local function python_pytest_cmd(cwd, extra)
	local py = lang.python_path(cwd)
	local runner = path_exists(cwd, "uv.lock") and { "uv", "run", "--locked" } or { py or "python3", "-m" }
	return vim.list_extend(runner, vim.list_extend({ "pytest" }, extra))
end

local function quickfix_task(name, cmd, relative_file_root)
	return {
		name = name,
		cmd = cmd,
		env = { NO_COLOR = "1" },
		strategy = { "jobstart", use_terminal = false },
		components = {
			"default",
			{
				"on_output_quickfix",
				errorformat = errorformat,
				open_on_exit = "failure",
				items_only = true,
				tail = false,
				relative_file_root = relative_file_root,
			},
		},
	}
end

local function go_test_under_cursor()
	for line = vim.api.nvim_win_get_cursor(0)[1], 1, -1 do
		local text = vim.api.nvim_buf_get_lines(0, line - 1, line, false)[1] or ""
		if text:match("^}") then
			break
		end
		if text:match("^func%s+") then
			return text:match("^func%s+(Test[%w_]*)%s*%(") or text:match("^func%s+(Example[%w_]*)%s*%(")
		end
	end
end

local function python_test_under_cursor()
	local row = vim.api.nvim_win_get_cursor(0)[1]
	local lines = vim.api.nvim_buf_get_lines(0, 0, row, false)
	local fn_name, fn_indent
	for i = row, 1, -1 do
		local line = lines[i]
		local indent, name = line:match("^(%s*)def%s+([%w_]+)%s*%(")
		if not name then
			indent, name = line:match("^(%s*)async%s+def%s+([%w_]+)%s*%(")
		end
		if name then
			if fn_name then
				if #indent == 0 then
					return fn_name
				end
			elseif vim.startswith(name, "test_") then
				fn_name, fn_indent = name, #indent
				if fn_indent == 0 then
					return fn_name
				end
			else
				return nil
			end
		elseif fn_name then
			local cls_indent, cls = line:match("^(%s*)class%s+([%w_]+)")
			if cls and #cls_indent < fn_indent then
				return cls .. "::" .. fn_name
			end
		end
	end
	return fn_name
end

local project_tasks = {
	name = "Project",
	generator = function()
		local cwd, tasks = vim.fn.getcwd(), {}
		local function exists(name) return path_exists(cwd, name) end
		local function add(name, tag, cmd, relative_file_root)
			tasks[#tasks + 1] = {
				name = name,
				tags = tag and { tag } or {},
				builder = function() return quickfix_task(name, cmd, relative_file_root) end,
			}
		end

		if exists("go.mod") then
			add("Go: build", "BUILD", { "go", "build", "./..." })
			add("Go: test", "TEST", { "go", "test", "-fullpath", "./..." })
		end
		if exists("CMakeLists.txt") then
			add("CMake: configure Debug", nil, {
				"cmake",
				"-S",
				".",
				"-B",
				"build",
				"-DCMAKE_BUILD_TYPE=Debug",
				"-DCMAKE_EXPORT_COMPILE_COMMANDS=ON",
			})
			add("CMake: build", "BUILD", { "cmake", "--build", "build", "--parallel" }, cwd .. "/build")
			add("CTest: test", "TEST", { "ctest", "--test-dir", "build", "--output-on-failure", "--no-tests=error" })
		end
		if vim.iter({ "pyproject.toml", "pytest.ini", "setup.py", "requirements.txt", "uv.lock" }):any(exists) then
			add("Python: pytest", "TEST", python_pytest_cmd(cwd, { "--tb=short", "--color=no" }))
		end
		if exists("package.json") then
			local manager = js_package_manager(cwd)
			local ok, pkg = pcall(
				function()
					return vim.json.decode(table.concat(vim.fn.readfile(vim.fs.joinpath(cwd, "package.json")), "\n"))
				end
			)
			local scripts = ok and type(pkg) == "table" and type(pkg.scripts) == "table" and pkg.scripts or {}
			for _, script in ipairs(vim.fn.sort(vim.tbl_keys(scripts))) do
				local tag = (script == "test" or vim.startswith(script, "test:")) and "TEST"
					or (script == "build" or script == "typecheck" or script == "type-check") and "BUILD"
					or nil
				add(manager .. ": " .. script, tag, { manager, "run", script })
			end
		end
		return tasks
	end,
}

local function run_task(tags)
	require("overseer").run_task(
		{ tags = tags, first = false, search_params = { dir = vim.fn.getcwd() } },
		function(_, err)
			if err then
				vim.notify(err, vim.log.levels.WARN, { title = "Tasks" })
			end
		end
	)
end

local function run_focused_test(nearest)
	local file = vim.api.nvim_buf_get_name(0)
	if file == "" then
		vim.notify("Save or open a file before running tests.", vim.log.levels.WARN, { title = "Tasks" })
		return
	end
	local cwd, ft = vim.fn.getcwd(), vim.bo.filetype
	local rel_file = vim.fn.fnamemodify(file, ":.")
	local name, cmd

	if ft == "go" then
		local rel_dir = vim.fn.fnamemodify(vim.fs.dirname(file), ":.")
		local pkg = (rel_dir == "." or rel_dir == "") and "." or ("./" .. rel_dir)
		local test_name = nearest and go_test_under_cursor() or nil
		if test_name then
			name = "Go: " .. test_name
			cmd = { "go", "test", "-v", "-fullpath", "-run", "^" .. test_name .. "$", pkg }
		else
			name = "Go: test " .. pkg
			cmd = { "go", "test", "-v", "-fullpath", pkg }
		end
	elseif ft == "python" then
		local node = nearest and python_test_under_cursor() or nil
		local target = node and (rel_file .. "::" .. node) or rel_file
		name = "Pytest: " .. (node or rel_file)
		cmd = python_pytest_cmd(cwd, { target, "-v", "--tb=short", "--color=no" })
	elseif vim.list_contains({ "javascript", "javascriptreact", "typescript", "typescriptreact" }, ft) then
		local vitest = vim.fs.joinpath(cwd, "node_modules/.bin/vitest")
		local jest = vim.fs.joinpath(cwd, "node_modules/.bin/jest")
		name = "Test: " .. rel_file
		if vim.fn.executable(vitest) == 1 then
			cmd = { vitest, "run", rel_file }
		elseif vim.fn.executable(jest) == 1 then
			cmd = { jest, rel_file }
		else
			cmd = { js_package_manager(cwd), "run", "test", "--", rel_file }
		end
	else
		vim.notify("No single-file test runner for filetype: " .. ft, vim.log.levels.WARN, { title = "Tasks" })
		return
	end

	require("overseer").new_task(quickfix_task(name, cmd)):start()
end

-- ---------------------------------------------------------------------------
-- Debugging helpers
-- ---------------------------------------------------------------------------
local function dap_server(command, args)
	return {
		type = "server",
		host = "127.0.0.1",
		port = "${port}",
		executable = { command = command, args = args, detached = false },
	}
end

local function nearest_go_test()
	local name = go_test_under_cursor()
	if name then
		return { "-test.run", "^" .. name .. "$" }
	end
	vim.notify("Place the cursor inside a Go Test* function.", vim.log.levels.WARN, { title = "Debug" })
	return require("dap").ABORT
end

local function dap_python_path()
	local client = vim.lsp.get_clients({ bufnr = 0, name = "pyright" })[1]
	return (client and vim.tbl_get(client.settings, "python", "pythonPath"))
		or lang.python_path(vim.fn.getcwd())
		or "python3"
end

return {
	{
		"stevearc/overseer.nvim",
		cmd = { "OverseerRun", "OverseerShell", "OverseerToggle", "OverseerTaskAction" },
		opts = {
			dap = false, -- enabled by nvim-dap below
			disable_template_modules = { "overseer.template.npm" },
			component_aliases = { default = { "on_exit_set_status", "on_complete_notify" } },
		},
		config = function(_, opts)
			local overseer = require("overseer")
			overseer.setup(opts)
			overseer.register_template(project_tasks)
		end,
		keys = {
			{ "<leader>tb", function() run_task({ "BUILD" }) end, desc = "Build or type-check" },
			{ "<leader>tt", function() run_task({ "TEST" }) end, desc = "Run project tests" },
			{ "<leader>tf", function() run_focused_test(false) end, desc = "Test current file" },
			{ "<leader>tn", function() run_focused_test(true) end, desc = "Test nearest" },
			{ "<leader>ta", function() run_task() end, desc = "Pick a task" },
			{ "<leader>tl", "<cmd>OverseerToggle<cr>", desc = "Task list and output" },
			{
				"<leader>tr",
				function()
					local tasks = require("overseer").list_tasks({
						filter = function(t) return t.time_start ~= nil end,
						sort = function(a, b) return (a.time_start or 0) > (b.time_start or 0) end,
					})
					if not tasks[1] then
						vim.notify("No task to rerun", vim.log.levels.INFO, { title = "Tasks" })
					elseif not tasks[1]:is_running() then
						tasks[1]:restart()
					end
				end,
				desc = "Rerun last task",
			},
		},
	},

	{
		"mfussenegger/nvim-dap",
		dependencies = {
			{ "igorlfs/nvim-dap-view", opts = { auto_toggle = true } },
			"stevearc/overseer.nvim",
		},
		cmd = { "DapContinue", "DapNew", "DapToggleBreakpoint", "DapShowLog", "DapViewToggle" },
		config = function()
			local dap = require("dap")

			-- Go (Delve)
			dap.adapters.delve = dap_server("dlv", { "dap", "--listen", "127.0.0.1:${port}" })
			dap.adapters.go = dap.adapters.delve
			dap.configurations.go = {
				{ name = "Go: debug package", type = "delve", request = "launch", program = "${fileDirname}" },
				{
					name = "Go: debug package tests",
					type = "delve",
					request = "launch",
					mode = "test",
					program = "${fileDirname}",
				},
				{
					name = "Go: debug nearest test",
					type = "delve",
					request = "launch",
					mode = "test",
					program = "${fileDirname}",
					args = nearest_go_test,
				},
			}

			-- C / C++ (CodeLLDB)
			dap.adapters.codelldb = dap_server("codelldb", { "--port", "${port}" })
			dap.adapters.lldb = dap.adapters.codelldb
			dap.configurations.cpp = {
				{
					name = "C/C++: debug executable",
					type = "codelldb",
					request = "launch",
					cwd = "${workspaceFolder}",
					program = function()
						local path = vim.fn.input({
							prompt = "Executable: ",
							default = vim.fn.getcwd() .. "/build/",
							completion = "file",
						})
						return vim.fn.executable(path) == 1 and path or dap.ABORT
					end,
				},
			}
			dap.configurations.c = dap.configurations.cpp

			-- Python (debugpy)
			dap.adapters.debugpy = function(callback, config)
				if config.request == "attach" and config.connect then
					callback({ type = "server", host = config.connect.host or "127.0.0.1", port = config.connect.port })
				else
					callback({ type = "executable", command = "debugpy-adapter", options = { detached = false } })
				end
			end
			dap.adapters.python = dap.adapters.debugpy
			dap.configurations.python = {
				{
					name = "Python: debug file",
					type = "debugpy",
					request = "launch",
					program = "${file}",
					cwd = "${workspaceFolder}",
					pythonPath = dap_python_path,
				},
				{
					name = "Python: debug pytest (file)",
					type = "debugpy",
					request = "launch",
					module = "pytest",
					args = { "${file}", "-v" },
					cwd = "${workspaceFolder}",
					pythonPath = dap_python_path,
				},
			}

			-- JavaScript / TypeScript (js-debug)
			dap.adapters["pwa-node"] = dap_server("js-debug-adapter", { "${port}", "127.0.0.1" })
			dap.adapters["pwa-chrome"] = dap.adapters["pwa-node"]
			local web_configs = {
				{
					name = "Node: debug file",
					type = "pwa-node",
					request = "launch",
					program = "${file}",
					cwd = "${workspaceFolder}",
					sourceMaps = true,
					runtimeArgs = function()
						return vim.fs.root(0, "node_modules/tsx/package.json") and { "--import", "tsx" } or {}
					end,
				},
				{
					name = "Node: attach (localhost:9229)",
					type = "pwa-node",
					request = "attach",
					address = "127.0.0.1",
					port = 9229,
					cwd = "${workspaceFolder}",
					sourceMaps = true,
				},
			}
			for _, ft in ipairs({ "javascript", "javascriptreact", "typescript", "typescriptreact" }) do
				dap.configurations[ft] = web_configs
			end

			-- Normalize VS Code's "node"/"chrome" types in .vscode/launch.json for js-debug.
			local aliases = { node = "pwa-node", chrome = "pwa-chrome" }
			local read_launch_json = dap.providers.configs["dap.launch.json"]
			dap.providers.configs["dap.launch.json"] = function(buf)
				local configs = read_launch_json(buf)
				for _, cfg in ipairs(configs) do
					cfg.type = aliases[cfg.type] or cfg.type
				end
				return configs
			end

			require("overseer").enable_dap()
		end,
		keys = {
			{ "<F5>", "<cmd>DapContinue<cr>", desc = "Debug: start or continue" },
			{ "<F9>", "<cmd>DapToggleBreakpoint<cr>", desc = "Debug: toggle breakpoint" },
			{ "<F10>", "<cmd>DapStepOver<cr>", desc = "Debug: step over" },
			{ "<F11>", "<cmd>DapStepInto<cr>", desc = "Debug: step into" },
			{ "<leader>dc", "<cmd>DapContinue<cr>", desc = "Start or continue" },
			{ "<leader>db", "<cmd>DapToggleBreakpoint<cr>", desc = "Toggle breakpoint" },
			{
				"<leader>dB",
				function()
					vim.ui.input({ prompt = "Breakpoint condition: " }, function(cond)
						if cond and cond ~= "" then
							require("dap").set_breakpoint(cond)
						end
					end)
				end,
				desc = "Conditional breakpoint",
			},
			{
				"<leader>dh",
				function() require("dap.ui.widgets").hover() end,
				mode = { "n", "x" },
				desc = "Hover inspect",
			},
			{ "<leader>dn", "<cmd>DapStepOver<cr>", desc = "Step over" },
			{ "<leader>di", "<cmd>DapStepInto<cr>", desc = "Step into" },
			{ "<leader>do", "<cmd>DapStepOut<cr>", desc = "Step out" },
			{ "<leader>dr", function() require("dap").run_last() end, desc = "Rerun debug session" },
			{ "<leader>dx", "<cmd>DapTerminate<cr>", desc = "Stop debugging" },
			{ "<leader>du", "<cmd>DapViewToggle<cr>", desc = "Toggle debug panel" },
		},
	},
}
