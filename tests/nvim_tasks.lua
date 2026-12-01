local root, plugin = unpack(arg)
vim.opt.runtimepath:prepend(root .. "/nvim")
vim.opt.runtimepath:prepend(plugin)

local dir = vim.fn.tempname()
vim.fn.mkdir(dir, "p")
dir = assert(vim.uv.fs_realpath(dir))
local repo = dir .. "/mono repo"
local package = repo .. "/apps/web"
local file = package .. "/src/index.ts"
vim.fn.mkdir(repo .. "/.git", "p")
vim.fn.mkdir(package .. "/src", "p")
vim.fn.writefile({ '{"name":"mono","scripts":{"test":"root"}}' }, repo .. "/package.json")
vim.fn.writefile({}, repo .. "/pnpm-lock.yaml")
vim.fn.writefile({ '{"name":"web","scripts":{"test":"web"}}' }, package .. "/package.json")
vim.fn.writefile({ "const s: string = 1;" }, file)
vim.cmd.cd(dir)
vim.cmd.edit(file)
vim.bo.filetype = "typescript"

local workspace = require("workspace")
assert(workspace.root() == repo, "Project search should use the Git root")
assert(vim.fn.getcwd() == dir, "Opening a file must not change the editor cwd")

local spec = dofile(root .. "/nvim/lua/plugins/tasks.lua")
local overseer = require("overseer")
spec.config(nil, spec.opts)
local task
overseer.run_task({ tags = { "TEST" } }, function(result) task = result end)
local function complete()
	assert(vim.wait(5000, function() return task and task:is_complete() end), "Test task did not finish")
end
complete()
assert(task.status == "FAILURE" and task.cwd == package, "Use the nearest package's test, not the monorepo's")
assert(vim.fn.filereadable(package .. "/test-runs") == 1, "The project package manager did not run")
local qf = vim.fn.getqflist()
assert(#qf == 1 and qf[1].lnum == 1 and qf[1].col == 7, vim.inspect(qf))
assert(vim.api.nvim_buf_get_name(qf[1].bufnr) == file, "Relative quickfix paths must resolve against the task cwd")
assert(vim.endswith(qf[1].text, "end of diagnostic"), "Long task errors must not be clipped")

for _, key in ipairs(spec.keys) do
	if key[1] == "<leader>tr" then
		key[2]()
	end
end
complete()
assert(#vim.fn.readfile(package .. "/test-runs") == 2, "Rerun must use the same test and cwd")
assert(vim.fn.getcwd() == dir, "Tasks must leave the editor cwd unchanged")

local cmake = dir .. "/native"
vim.fn.mkdir(cmake .. "/src", "p")
vim.fn.writefile({ "project(native)" }, cmake .. "/CMakeLists.txt")
vim.fn.writefile({ "add_executable(native main.cpp)" }, cmake .. "/src/CMakeLists.txt")
local native
overseer.run_task({
	name = "CMake: build",
	search_params = { dir = cmake .. "/src" },
	autostart = false,
}, function(result) native = result end)
assert(native and native.cwd == cmake, "Build from the top-level CMake project, not its source subdirectory")

vim.fn.mkdir(dir .. "/.vscode", "p")
vim.fn.writefile({ '{"tasks":[]}' }, dir .. "/.vscode/tasks.json")
vim.fn.mkdir(repo .. "/.vscode", "p")
vim.fn.writefile({
	"{ // Reuse a project task without inheriting the editor's cwd.",
	[=["tasks":[{"label":"Prepare","type":"process","command":"/bin/echo",]=],
	[=["args":["${workspaceFolder}","${relativeFile}","${workspaceFolderBasename}"]}]}]=],
}, repo .. "/.vscode/tasks.json")
vim.cmd.edit(file)
local imported
overseer.run_task({ name = "Prepare", autostart = false }, function(result) imported = result end)
assert(imported and imported.cwd == repo, "Prefer the tasks.json of the current file over the editor cwd")
assert(
	vim.deep_equal(imported.cmd, { "/bin/echo", repo, "apps/web/src/index.ts", "mono repo" }),
	vim.inspect(imported.cmd)
)
assert(vim.fn.getcwd() == dir, "Importing a project task must not change the editor cwd")
