local root, dap_path, overseer_path = unpack(arg)
vim.opt.runtimepath:prepend(root .. "/nvim")
vim.opt.runtimepath:prepend(dap_path)
vim.opt.runtimepath:prepend(overseer_path)
local function spec(name)
	for _, plugin in ipairs(dofile(root .. "/nvim/lua/plugins/runtime.lua")) do
		if plugin[1] == name then
			return plugin
		end
	end
	error(name .. " configuration missing")
end
local tasks = spec("stevearc/overseer.nvim")
tasks.config(nil, tasks.opts)
spec("mfussenegger/nvim-dap").config()

local dir = vim.fn.tempname()
vim.fn.mkdir(dir, "p")
dir = assert(vim.uv.fs_realpath(dir))
local project = dir .. "/project path"
vim.fn.mkdir(project .. "/.vscode", "p")
vim.fn.mkdir(project .. "/src", "p")
vim.fn.writefile({
	[=[{"configurations":[{"type":"node","name":"Server","request":"launch",]=],
	[=["program":"${workspaceFolder}/src/main.ts","args":["${workspaceFolderBasename}"],]=],
	[=["preLaunchTask":"Prepare"}]}]=],
}, project .. "/.vscode/launch.json")
vim.fn.writefile({
	[=[{"tasks":[{"label":"Prepare","type":"process","command":"touch","args":["${workspaceFolder}/prepared"]}]}]=],
}, project .. "/.vscode/tasks.json")
vim.cmd.cd(project)
vim.cmd.edit(project .. "/src/main.ts")

-- launch.json uses VS Code's "node" type, which js-debug knows as "pwa-node".
local dap = require("dap")
local configs = dap.providers.configs["dap.launch.json"](0)
assert(#configs == 1, "Load the working directory's launch.json")

local prepared, resolved
dap.adapters["pwa-node"] = function(_, config)
	prepared = vim.fn.filereadable(project .. "/prepared") == 1
	resolved = config
end
dap.run(configs[1])
assert(vim.wait(5000, function() return prepared ~= nil end), "Could not start debug adapter after preLaunchTask")
assert(prepared, "The project task must finish before the adapter starts")
assert(resolved.program == project .. "/src/main.ts" and resolved.args[1] == "project path", vim.inspect(resolved))
assert(vim.fn.getcwd() == project, "Launching project configurations must not change the editor cwd")

vim.fn.writefile({
	"package main",
	"func main() {}",
	"func TestWidget(t *testing.T) {",
	"\t_ = t",
	"}",
}, project .. "/main_test.go")
vim.cmd.edit(project .. "/main_test.go")
local nearest = dap.configurations.go[3]
vim.api.nvim_win_set_cursor(0, { 2, 0 })
assert(nearest.args() == dap.ABORT, "Outside a test function, nearest-test debug should abort cleanly")
vim.api.nvim_win_set_cursor(0, { 4, 1 })
assert(
	vim.deep_equal(nearest.args(), { "-test.run", "^TestWidget$" }),
	"Nearest Go test should target the enclosing Test* function"
)
