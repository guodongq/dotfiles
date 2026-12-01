local workspace = require("workspace")
local join = vim.fs.joinpath
local web_filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" }

local function tool(name, hint)
	local path = vim.fn.exepath(name)
	if path ~= "" then
		return path
	end
	vim.notify(name .. " not found. " .. hint, vim.log.levels.ERROR, { title = "Debug" })
end

local function tcp(command, args, cwd)
	return {
		type = "server",
		host = "127.0.0.1",
		port = "${port}",
		executable = { command = command, args = args, cwd = cwd, detached = false },
	}
end

local function lldb_dap()
	local path = vim.fn.exepath("lldb-dap")
	if path ~= "" then
		return path
	end
	if vim.fn.has("mac") == 1 and vim.fn.executable("xcrun") == 1 then
		local result = vim.system({ "xcrun", "--find", "lldb-dap" }, { text = true }):wait(1500)
		if result.code == 0 then
			return vim.trim(result.stdout)
		end
	end
end

local function project_dir(markers) return vim.fs.root(0, markers) or workspace.root() end

local function go_package()
	local dir = workspace.directory()
	-- Delve passes this path to go build, which rejects aliases outside its resolved module root.
	return vim.uv.fs_realpath(dir) or dir
end

local function go_dir() return vim.fs.root(go_package(), { "go.mod", "go.work" }) or workspace.root() end

local function python_dir()
	local client = vim.lsp.get_clients({ bufnr = 0, name = "pyright" })[1]
	return client and client.root_dir or workspace.python_root(0) or workspace.root()
end

local function native_dir()
	return workspace.cmake_root(workspace.directory()) or project_dir({ { "Makefile", "makefile", "GNUmakefile" } })
end

local function launch_configs(dap)
	local vscode = require("dap.ext.vscode")
	dap.providers.configs["dap.launch.json"] = function(buf)
		local file = workspace.vscode_file("launch.json", workspace.directory(buf))
		if not file then
			return {}
		end
		local root = vim.fs.dirname(vim.fs.dirname(file))
		local ok, configs = pcall(vscode.getconfigs, file)
		if not ok then
			vim.notify(configs, vim.log.levels.WARN, { title = "Debug" })
			return {}
		end

		local function expand(value)
			if type(value) == "table" then
				return vim.tbl_map(expand, value)
			elseif type(value) == "string" then
				return (
					value
						:gsub("${workspaceFolder}", function() return root end)
						:gsub("${workspaceFolderBasename}", function() return vim.fs.basename(root) end)
				)
			end
			return value
		end

		local aliases = { node = "pwa-node", chrome = "pwa-chrome" }
		for _, config in ipairs(configs) do
			config.type = aliases[config.type] or config.type
			local original = getmetatable(config)
			-- Preserve nvim-dap's on-demand launch.json input prompts.
			setmetatable(config, {
				__call = function()
					local resolved = expand(original and original.__call(config) or config)
					resolved.cwd = resolved.cwd or root
					return resolved
				end,
			})
		end
		return configs
	end
end

local function setup()
	local dap = require("dap")

	dap.adapters.delve = function(callback, config)
		local dlv = tool("dlv", "Install Delve with :MasonInstall delve.")
		if dlv then
			callback(tcp(dlv, { "dap", "--listen", "127.0.0.1:${port}" }, config.cwd))
		end
	end
	dap.adapters.go = dap.adapters.delve
	dap.configurations.go = {
		{
			name = "Go: debug package",
			type = "delve",
			request = "launch",
			program = go_package,
			cwd = go_dir,
		},
		{
			name = "Go: debug package tests",
			type = "delve",
			request = "launch",
			mode = "test",
			program = go_package,
			cwd = go_dir,
		},
	}

	dap.adapters.codelldb = function(callback)
		local cmd = tool("codelldb", "Install with :MasonInstall codelldb or put lldb-dap on PATH.")
		if cmd then
			callback(tcp(cmd, { "--port", "${port}" }))
		end
	end
	dap.adapters["lldb-dap"] = function(callback)
		local cmd = lldb_dap()
		if cmd then
			callback({ type = "executable", command = cmd, options = { detached = false } })
		else
			dap.adapters.codelldb(callback)
		end
	end
	dap.adapters.lldb = dap.adapters["lldb-dap"]
	dap.configurations.c = {
		{
			name = "C/C++: debug executable",
			type = "lldb-dap",
			request = "launch",
			cwd = native_dir,
			program = function()
				local root = native_dir()
				local build = join(root, "build")
				local start = (vim.fn.isdirectory(build) == 1 and build or root) .. "/"
				local path = vim.fn.input({ prompt = "Debug executable: ", default = start, completion = "file" })
				if not path or path == "" or path == start then
					return dap.ABORT
				end
				path = vim.fs.normalize(path)
				if not vim.startswith(path, "/") then
					path = join(root, path)
				end
				if vim.fn.isdirectory(path) == 1 or vim.fn.executable(path) == 0 then
					vim.notify("Build a Debug executable first: " .. path, vim.log.levels.WARN, { title = "Debug" })
					return dap.ABORT
				end
				return vim.uv.fs_realpath(path) or path
			end,
		},
	}
	dap.configurations.cpp = dap.configurations.c

	dap.adapters.debugpy = function(callback, config)
		if config.request == "attach" and config.connect then
			callback({ type = "server", host = config.connect.host or "127.0.0.1", port = config.connect.port })
			return
		end
		local cmd = tool("debugpy-adapter", "Install with :MasonInstall debugpy.")
		if cmd then
			callback({ type = "executable", command = cmd, options = { detached = false } })
		end
	end
	dap.adapters.python = dap.adapters.debugpy
	dap.configurations.python = {
		{
			name = "Python: debug file",
			type = "debugpy",
			request = "launch",
			program = "${file}",
			cwd = python_dir,
			pythonPath = function()
				local client = vim.lsp.get_clients({ bufnr = 0, name = "pyright" })[1]
				local selected = client and vim.tbl_get(client.settings, "python", "pythonPath")
				return selected or workspace.python(python_dir()) or "python3"
			end,
		},
	}

	dap.adapters["pwa-node"] = function(callback)
		local cmd = tool("js-debug-adapter", "Install with :MasonInstall js-debug-adapter.")
		if cmd then
			callback(tcp(cmd, { "${port}", "127.0.0.1" }))
		end
	end
	dap.adapters["pwa-chrome"] = dap.adapters["pwa-node"]
	local web = {
		{
			name = "Node: debug file",
			type = "pwa-node",
			request = "launch",
			program = "${file}",
			cwd = function() return project_dir("package.json") end,
			runtimeArgs = function()
				return vim.fs.root(0, "node_modules/tsx/package.json") and { "--import", "tsx" } or {}
			end,
			sourceMaps = true,
		},
		{
			name = "Node: attach (localhost:9229)",
			type = "pwa-node",
			request = "attach",
			address = "127.0.0.1",
			port = 9229,
			cwd = function() return project_dir("package.json") end,
			sourceMaps = true,
		},
	}
	for _, ft in ipairs(web_filetypes) do
		dap.configurations[ft] = web
	end

	launch_configs(dap)
	require("overseer").enable_dap()
end

return {
	"mfussenegger/nvim-dap",
	dependencies = {
		{ "igorlfs/nvim-dap-view", opts = { auto_toggle = true } },
		"stevearc/overseer.nvim",
	},
	cmd = { "DapContinue", "DapNew", "DapToggleBreakpoint", "DapShowLog", "DapViewToggle" },
	config = setup,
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
				vim.ui.input({ prompt = "Breakpoint condition: " }, function(condition)
					if condition and condition ~= "" then
						require("dap").set_breakpoint(condition)
					end
				end)
			end,
			desc = "Conditional breakpoint",
		},
		{ "<leader>dn", "<cmd>DapStepOver<cr>", desc = "Step over" },
		{ "<leader>di", "<cmd>DapStepInto<cr>", desc = "Step into" },
		{ "<leader>do", "<cmd>DapStepOut<cr>", desc = "Step out" },
		{ "<leader>dr", function() require("dap").run_last() end, desc = "Rerun debug session" },
		{ "<leader>dx", "<cmd>DapTerminate<cr>", desc = "Stop debugging" },
		{ "<leader>du", "<cmd>DapViewToggle<cr>", desc = "Toggle debug panel" },
	},
}
