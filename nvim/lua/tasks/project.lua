local workspace = require("workspace")
local join = vim.fs.joinpath
local exists = vim.uv.fs_stat
local errorformat = table.concat({
	"%f(%l\\,%c): %m", -- TypeScript's non-pretty output
	"%f:%l:%c - %m",
	"%f:%l:%c: %m",
	"%f:%l: %m",
	"%-G%.%#",
}, ",")

local lockfiles = {
	{ "pnpm-lock.yaml", manager = "pnpm" },
	{ "yarn.lock", manager = "yarn" },
	{ "bun.lock", "bun.lockb", manager = "bun" },
	{ "package-lock.json", "npm-shrinkwrap.json", manager = "npm" },
}

local function package_json(root)
	local ok, data = pcall(
		function() return vim.json.decode(table.concat(vim.fn.readfile(join(root, "package.json")), "\n")) end
	)
	return ok and type(data) == "table" and data or {}
end

local function package_manager(root, package)
	local markers = {}
	for _, spec in ipairs(lockfiles) do
		vim.list_extend(markers, spec)
	end
	local lock_root = vim.fs.root(root, { markers }) or root
	local declared = package.packageManager or (lock_root ~= root and package_json(lock_root).packageManager)
	local manager = type(declared) == "string" and declared:match("^(%a+)@")
	for _, spec in ipairs(lockfiles) do
		if manager == spec.manager then
			return manager
		end
	end
	for _, spec in ipairs(lockfiles) do
		for _, marker in ipairs(spec) do
			if exists(join(lock_root, marker)) then
				return spec.manager
			end
		end
	end
	return "npm"
end

return {
	name = "Project",
	generator = function(opts)
		local dir = opts.dir
		local git = vim.fs.root(dir, ".git")
		local stop = git and vim.fs.dirname(git)
		local tasks = {}

		local function add(name, tag, cmd, cwd, relative_file_root)
			tasks[#tasks + 1] = {
				name = name,
				tags = tag and { tag } or {},
				builder = function()
					return {
						cmd = cmd,
						cwd = cwd,
						env = { NO_COLOR = "1" },
						-- Parse full diagnostic lines, even in a narrow terminal.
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
				end,
			}
		end

		local go = vim.fs.root(dir, "go.mod")
		if go then
			add("Go: build module", "BUILD", { "go", "build", "./..." }, go)
			add("Go: test module", "TEST", { "go", "test", "./..." }, go)
		end

		local root = workspace.cmake_root(dir)
		if root then
			add("CMake: configure Debug", nil, {
				"cmake",
				"-S",
				".",
				"-B",
				"build",
				"-DCMAKE_BUILD_TYPE=Debug",
				"-DCMAKE_EXPORT_COMPILE_COMMANDS=ON",
			}, root)
			add("CMake: build", "BUILD", { "cmake", "--build", "build" }, root, join(root, "build"))
			add(
				"CTest: test",
				"TEST",
				{ "ctest", "--test-dir", "build", "--output-on-failure", "--no-tests=error" },
				root
			)
		else
			local make = vim.fs.root(dir, { { "Makefile", "makefile", "GNUmakefile" } })
			if make then
				add("Make: build", "BUILD", { "make" }, make)
				add("Make: test", "TEST", { "make", "test" }, make)
			end
		end

		local py = workspace.python_root(dir)
		if py then
			local python = workspace.python(py)
			local check = { "pyright" }
			if python then
				vim.list_extend(check, { "--pythonpath", python })
			end
			add("Python: type-check", "BUILD", check, py)
			local pytest = exists(join(py, "uv.lock")) and { "uv", "run", "--locked", "pytest" }
				or { python or "python3", "-m", "pytest" }
			add("Python: pytest", "TEST", vim.list_extend(pytest, { "--tb=short", "--color=no" }), py)
		end

		for _, file in
			ipairs(vim.fs.find("package.json", { upward = true, path = dir, stop = stop, limit = math.huge }))
		do
			local root = vim.fs.dirname(file)
			local package = package_json(root)
			if type(package.scripts) == "table" and next(package.scripts) then
				local manager = package_manager(root, package)
				for _, script in ipairs(vim.fn.sort(vim.tbl_keys(package.scripts))) do
					local tag
					if script == "test" or vim.startswith(script, "test:") then
						tag = "TEST"
					elseif script == "build" or script == "typecheck" or script == "type-check" then
						tag = "BUILD"
					end
					add(manager .. ": " .. script, tag, { manager, "run", script }, root)
				end
				break
			end
		end

		return tasks
	end,
}
