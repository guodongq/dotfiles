local root, dap_path, overseer_path = unpack(arg)
vim.opt.runtimepath:prepend(root .. "/nvim")
vim.opt.runtimepath:prepend(dap_path)
vim.opt.runtimepath:prepend(overseer_path)
local tasks = dofile(root .. "/nvim/lua/plugins/tasks.lua")
tasks.config(nil, tasks.opts)
dofile(root .. "/nvim/lua/plugins/debug.lua").config()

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
vim.cmd.cd(dir)
vim.cmd.edit(project .. "/src/main.ts")

local dap = require("dap")
local configs = dap.providers.configs["dap.launch.json"](0)
assert(#configs == 1, "Load the project's launch.json even when Neovim started elsewhere")
local config = configs[1]()
assert(config.type == "pwa-node" and config.cwd == project, vim.inspect(config))
assert(config.program == project .. "/src/main.ts" and config.args[1] == "project path", vim.inspect(config))

local prepared
dap.adapters["pwa-node"] = function() prepared = vim.fn.filereadable(project .. "/prepared") == 1 end
dap.run(configs[1])
assert(vim.wait(5000, function() return prepared ~= nil end), "Could not start debug adapter after preLaunchTask")
assert(prepared, "The project task must finish before the adapter starts")
assert(vim.fn.getcwd() == dir, "Launching project configurations must not change the editor cwd")

local go = project .. "/go"
vim.fn.mkdir(go .. "/cmd", "p")
vim.fn.writefile({ "module example.invalid/fixture", "go 1.22" }, go .. "/go.mod")
vim.fn.writefile({ "package main", "func main() {}" }, go .. "/cmd/main.go")
assert(vim.uv.fs_symlink(go, dir .. "/go-link"))
vim.cmd.edit(dir .. "/go-link/cmd/main.go")
local package = dap.configurations.go[1]
assert(package.program() == go .. "/cmd" and package.cwd() == go, "Go debug paths must use the real module location")
