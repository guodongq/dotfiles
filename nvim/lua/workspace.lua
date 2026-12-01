local M = {}

local project_markers = {
	"go.work",
	"go.mod",
	"CMakeLists.txt",
	"Makefile",
	"pyproject.toml",
	"pyrightconfig.json",
	"requirements.txt",
	"package.json",
	"tsconfig.json",
	"deno.json",
}

function M.directory(buf)
	buf = buf or 0
	local name = vim.api.nvim_buf_get_name(buf)
	if name ~= "" and vim.bo[buf].buftype == "" then
		return vim.fs.dirname(name)
	end
	return vim.fn.getcwd(0)
end

function M.root(buf)
	local dir = M.directory(buf)
	return vim.fs.root(dir, { ".git", project_markers }) or dir
end

function M.cmake_root(dir)
	local git = vim.fs.root(dir, ".git")
	-- Prefer the top-level project over add_subdirectory lists.
	local files = vim.fs.find("CMakeLists.txt", {
		path = dir,
		upward = true,
		stop = git and vim.fs.dirname(git),
		type = "file",
		limit = math.huge,
	})
	return files[#files] and vim.fs.dirname(files[#files])
end

function M.vscode_file(name, dir)
	local git = vim.fs.root(dir, ".git")
	return vim.fs.find(vim.fs.joinpath(".vscode", name), {
		path = dir,
		upward = true,
		stop = git and vim.fs.dirname(git),
		type = "file",
	})[1]
end

function M.python_root(source)
	return vim.fs.root(source, {
		"pyrightconfig.json",
		"pyproject.toml",
		{ "uv.lock", "pytest.ini", "setup.py", "setup.cfg", "requirements.txt", "Pipfile" },
	})
end

function M.python(root)
	local function interpreter(env)
		if env and env ~= "" then
			local python = vim.fs.joinpath(env, "bin/python")
			if vim.fn.executable(python) == 1 then
				return python
			end
		end
	end
	return interpreter(root and vim.fs.joinpath(root, ".venv"))
		or interpreter(vim.env.VIRTUAL_ENV)
		or interpreter(vim.env.CONDA_PREFIX)
end

return M
