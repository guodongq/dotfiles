local workspace = require("workspace")

return {
	name = "VS Code",
	generator = function(opts)
		local file = workspace.vscode_file("tasks.json", opts.dir)
		if not file then
			return {}
		end
		local read = require("overseer.files").load_json_file
		local ok, content = pcall(read, file)
		if not ok or type(content) ~= "table" or not vim.islist(content.tasks) then
			vim.notify("Invalid task configuration: " .. file, vim.log.levels.WARN)
			return {}
		end

		local root = vim.fs.dirname(vim.fs.dirname(file))
		local os = vim.fn.has("mac") == 1 and "osx" or "linux"
		local defaults = vim.tbl_extend("force", {}, content)
		defaults.version, defaults.tasks = nil, nil
		defaults = vim.tbl_deep_extend("force", { options = { cwd = root } }, defaults, content[os] or {})

		-- Overseer's built-in provider resolves these paths against the editor cwd.
		local variables = require("overseer.vscode.variables").precalculate_vars()
		variables.workspaceFolder = root
		variables.workspaceRoot = root
		variables.workspaceFolderBasename = vim.fs.basename(root)
		variables.cwd = root
		variables.relativeFile = vim.fs.relpath(root, variables.file) or variables.relativeFile
		variables.relativeFileDirname = vim.fs.dirname(variables.relativeFile)

		local convert = require("overseer.vscode").convert_vscode_task
		local templates = {}
		for _, task in ipairs(content.tasks) do
			local template = convert(vim.tbl_deep_extend("force", defaults, task, task[os] or {}), variables)
			if template then
				templates[#templates + 1] = template
			end
		end
		return templates
	end,
}
