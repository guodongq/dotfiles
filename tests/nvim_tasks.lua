local root, plugin = unpack(arg)
vim.opt.runtimepath:prepend(root .. "/nvim")
vim.opt.runtimepath:prepend(plugin)

-- A project is Neovim's working directory, whichever file is open.
local dir = vim.fn.tempname()
vim.fn.mkdir(dir, "p")
dir = assert(vim.uv.fs_realpath(dir))
local web = dir .. "/web project"
local native = dir .. "/native"
local file = web .. "/src/index.ts"
vim.fn.mkdir(web .. "/src", "p")
vim.fn.mkdir(web .. "/.vscode", "p")
vim.fn.mkdir(native, "p")
vim.fn.writefile({ '{"scripts":{"build":"tsc","test":"vitest"}}' }, web .. "/package.json")
vim.fn.writefile({}, web .. "/pnpm-lock.yaml")
vim.fn.writefile({ "const s: string = 1;" }, file)
vim.fn.writefile({
	[=[{"tasks":[{"label":"Prepare","type":"process","command":"/bin/echo",]=],
	[=["args":["${workspaceFolder}","${relativeFile}","${workspaceFolderBasename}"]}]}]=],
}, web .. "/.vscode/tasks.json")
vim.fn.writefile({ "module example.invalid/app", "go 1.22" }, native .. "/go.mod")
vim.fn.writefile({ "project(native)" }, native .. "/CMakeLists.txt")
vim.cmd.cd(web)
vim.cmd.edit(file)
vim.bo.filetype = "typescript"

local function spec(file, name)
	for _, plugin in ipairs(dofile(root .. "/nvim/lua/plugins/" .. file)) do
		if plugin[1] == name then
			return plugin
		end
	end
	error(name .. " configuration missing")
end

local spec_overseer = spec("runtime.lua", "stevearc/overseer.nvim")
local overseer = require("overseer")
spec_overseer.config(nil, spec_overseer.opts)
local function key(lhs)
	return vim.iter(spec_overseer.keys):find(function(candidate) return candidate[1] == lhs end)[2]
end
local function finished_task()
	local function done()
		local task = overseer.list_tasks()[1]
		return task and task:is_complete()
	end
	assert(vim.wait(5000, done), "Test task did not finish")
	return overseer.list_tasks()[1]
end

key("<leader>tt")()
local task = finished_task()
assert(task.status == "FAILURE" and task.cwd == web, "Tests should run in the working directory")
assert(vim.fn.filereadable(web .. "/test-runs") == 1, "The project's package manager did not run")
local qf = vim.fn.getqflist()
assert(#qf == 1 and qf[1].lnum == 1 and qf[1].col == 7, vim.inspect(qf))
assert(vim.api.nvim_buf_get_name(qf[1].bufnr) == file, "Relative quickfix paths must resolve against the task cwd")
assert(vim.endswith(qf[1].text, "end of diagnostic"), "Long task errors must not be clipped")

key("<leader>tr")()
finished_task()
assert(#vim.fn.readfile(web .. "/test-runs") == 2, "Rerun must use the same test and cwd")
assert(vim.fn.getcwd() == web, "Tasks must leave the editor cwd unchanged")

-- Overseer's built-in template reads the working directory's .vscode/tasks.json.
local prepare
overseer.run_task({ name = "Prepare", autostart = false }, function(result) prepare = result end)
assert(
	prepare and vim.deep_equal(prepare.cmd, { "/bin/echo", web, "src/index.ts", "web project" }),
	vim.inspect(prepare and prepare.cmd)
)

-- Tasks follow the working directory, not the directory of the open file.
vim.cmd.cd(native)
local go, cmake
overseer.run_task({ name = "Go: test", autostart = false }, function(result) go = result end)
overseer.run_task({ name = "CMake: build", autostart = false }, function(result) cmake = result end)
assert(go and go.cwd == native, "Go tasks should run in the working directory")
assert(vim.list_contains(go.cmd, "-fullpath"), "Go test tasks must use -fullpath for nested package quickfix")
assert(cmake and cmake.cwd == native, "CMake tasks should run in the working directory")
assert(vim.deep_equal(cmake.cmd, { "cmake", "--build", "build", "--parallel" }), vim.inspect(cmake.cmd))

-- Focused test runners (<leader>tf file / <leader>tn nearest) build targeted commands for Go and Python.
local started = {}
local orig_new_task = overseer.new_task
overseer.new_task = function(opts)
	started[#started + 1] = opts
	return { start = function() end }
end

vim.fn.mkdir(native .. "/pkg", "p")
local go_test = native .. "/pkg/math_test.go"
vim.fn.writefile({
	"package pkg",
	"func TestAdd(t *testing.T) {",
	"	_ = 1 + 1",
	"}",
}, go_test)
vim.cmd.edit(go_test)
vim.bo.filetype = "go"
vim.api.nvim_win_set_cursor(0, { 3, 0 })
key("<leader>tn")()
assert(
	vim.deep_equal(started[#started].cmd, { "go", "test", "-v", "-fullpath", "-run", "^TestAdd$", "./pkg" }),
	vim.inspect(started[#started].cmd)
)
key("<leader>tf")()
assert(
	vim.deep_equal(started[#started].cmd, { "go", "test", "-v", "-fullpath", "./pkg" }),
	vim.inspect(started[#started].cmd)
)

local py_test = native .. "/test_math.py"
vim.fn.writefile({
	"class TestMath:",
	"    def test_add(self):",
	"        assert 1 + 1 == 2",
	"",
	"def test_standalone():",
	"    assert True",
}, py_test)
vim.cmd.edit(py_test)
vim.bo.filetype = "python"
vim.api.nvim_win_set_cursor(0, { 3, 0 })
key("<leader>tn")()
assert(vim.list_contains(started[#started].cmd, "test_math.py::TestMath::test_add"), vim.inspect(started[#started].cmd))
vim.api.nvim_win_set_cursor(0, { 6, 0 })
key("<leader>tn")()
assert(vim.list_contains(started[#started].cmd, "test_math.py::test_standalone"), vim.inspect(started[#started].cmd))
key("<leader>tf")()
assert(vim.list_contains(started[#started].cmd, "test_math.py"), vim.inspect(started[#started].cmd))
overseer.new_task = orig_new_task
