-- Language servers must start with blink.cmp's completion capabilities.
local root = assert(arg[1], "repository root required")
vim.opt.runtimepath:prepend(root .. "/nvim")
vim.opt.runtimepath:prepend(assert(arg[2], "installed lazy.nvim path required"))

local function spec(file, name, dir)
	for _, plugin in ipairs(dofile(root .. "/nvim/lua/plugins/" .. file)) do
		if plugin[1] == name then
			plugin.dir = dir
			return plugin
		end
	end
	error(name .. " configuration missing")
end

local blink = spec("editor.lua", "saghen/blink.cmp", assert(arg[3], "installed blink.cmp path required"))
-- Use the Lua matcher so the test never downloads native binaries.
blink.opts = vim.tbl_deep_extend("force", blink.opts, {
	fuzzy = { implementation = "lua", prebuilt_binaries = { download = false } },
})
local lsp = spec("lsp.lua", "neovim/nvim-lspconfig", assert(arg[4], "installed nvim-lspconfig path required"))
local conform = spec("lsp.lua", "stevearc/conform.nvim", assert(arg[5], "installed conform.nvim path required"))
-- Keep the real blink.cmp dependency; stub Mason and capture what servers would start with.
lsp.dependencies = vim.tbl_filter(function(dependency) return dependency == "saghen/blink.cmp" end, lsp.dependencies)
package.loaded["mason-lspconfig"] = { setup = function() end }
local capabilities, enabled
vim.lsp.enable = function(names)
	enabled = names
	capabilities = vim.lsp.config["*"].capabilities
end

vim.o.loadplugins = true
require("lazy").setup({ blink, lsp, conform }, {
	install = { missing = false },
	rocks = { enabled = false },
	local_spec = false,
	change_detection = { enabled = false },
	readme = { enabled = false },
	performance = { rtp = { reset = false } },
	lockfile = vim.fn.stdpath("state") .. "/lazy-lock.json",
})
assert(vim.list_contains(enabled, "vtsls") and not vim.list_contains(enabled, "ts_ls"), "Enable one TypeScript client")
assert(
	vim.deep_equal(capabilities, require("blink.cmp").get_lsp_capabilities()),
	"LSP servers start without completion capabilities"
)

local project = vim.fn.tempname()
vim.fn.mkdir(project .. "/package", "p")
vim.fn.mkdir(project .. "/node_modules/.bin", "p")
assert(vim.uv.fs_symlink("/bin/cat", project .. "/node_modules/.bin/biome"))
assert(vim.uv.fs_symlink("/bin/cat", project .. "/node_modules/.bin/prettier"))
vim.fn.writefile({ "{}" }, project .. "/biome.json")
vim.fn.writefile({ "{}" }, project .. "/package/.prettierrc.json")
vim.cmd.edit(project .. "/main.ts")
vim.bo.filetype = "typescript"
local format = require("conform")
local selected = format.list_formatters(0)
assert(#selected == 1 and selected[1].name == "biome", "Biome projects should not use Prettier")
vim.cmd.edit(project .. "/package/view.tsx")
vim.bo.filetype = "typescriptreact"
selected = format.list_formatters(0)
assert(#selected == 1 and selected[1].name == "prettier", "The closer formatter config should win")

local interpreter = project .. "/.venv/bin/python"
vim.fn.mkdir(vim.fs.dirname(interpreter), "p")
vim.fn.writefile({ "#!/bin/sh" }, interpreter)
assert(vim.fn.setfperm(interpreter, "rwx------") == 1)
local pyright = vim.lsp.config.pyright
local config = vim.deepcopy(pyright)
config.root_dir = project
config.before_init({}, config)
assert(config.settings.python.pythonPath == interpreter, "Pyright did not select the project's venv")
assert(not pyright.settings.python.pythonPath, "Python interpreter leaked to all projects")

io.stdout:write("LSP checks passed\n")
