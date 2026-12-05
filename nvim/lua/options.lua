-- Leaders must be set before lazy.nvim loads plugin keymaps.
vim.g.mapleader = " "
vim.g.maplocalleader = " "
vim.g.autoformat = true -- toggled via <leader>uf

-- No remote plugins: skip the Node.js, Perl, Python and Ruby providers.
vim.g.loaded_node_provider = 0
vim.g.loaded_perl_provider = 0
vim.g.loaded_python3_provider = 0
vim.g.loaded_ruby_provider = 0

-- Appearance
vim.o.termguicolors = true
vim.o.number = true
vim.o.cursorline = true
vim.o.signcolumn = "yes"
vim.o.breakindent = true
vim.o.linebreak = true
vim.o.scrolloff = 10
vim.o.winborder = "rounded"
vim.o.showmode = false -- statusline shows the mode

-- Indentation defaults (.editorconfig overrides per project)
vim.o.expandtab = true
vim.o.tabstop = 4
vim.o.shiftwidth = 0 -- 0 follows tabstop

-- Editing
vim.o.mouse = "a"
vim.o.undofile = true
vim.o.confirm = true
vim.o.updatetime = 250
vim.o.timeoutlen = 300
vim.o.clipboard = "unnamedplus"

-- Prefer native providers; fall back to Windows tools on WSL without a clipboard tool.
if vim.fn.has("wsl") == 1 and vim.g.clipboard == nil then
	local function has(cmd) return vim.fn.executable(cmd) == 1 end
	local native = has("win32yank.exe")
		or ((vim.env.WAYLAND_DISPLAY or "") ~= "" and has("wl-copy") and has("wl-paste"))
		or ((vim.env.DISPLAY or "") ~= "" and (has("xclip") or has("xsel")))
	if not native and has("clip.exe") and has("powershell.exe") then
		local function copy(lines)
			-- clip.exe needs UTF-16LE for non-ASCII text.
			local text = vim.iconv(table.concat(lines, "\n"), "utf-8", "utf-16le")
			local result = vim.system({ "clip.exe" }, { stdin = text }):wait()
			assert(result.code == 0, result.stderr)
		end
		local paste = {
			"powershell.exe",
			"-NoLogo",
			"-NoProfile",
			"-NonInteractive",
			"-Command",
			"[Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false); "
				.. '[Console]::Write(([string](Get-Clipboard -Raw)).Replace("`r`n", "`n"))',
		}
		vim.g.clipboard = {
			name = "WSL",
			copy = { ["+"] = copy, ["*"] = copy },
			paste = { ["+"] = paste, ["*"] = paste },
			cache_enabled = 0,
		}
	end
end

-- Search: ignore case unless the pattern contains capitals.
vim.o.ignorecase = true
vim.o.smartcase = true
vim.o.inccommand = "split"

-- Windows and Treesitter folds (open by default)
vim.o.splitright = true
vim.o.splitbelow = true
vim.o.foldmethod = "expr"
vim.o.foldexpr = "v:lua.vim.treesitter.foldexpr()"
vim.o.foldlevel = 99

-- Filetypes
vim.filetype.add({ extension = { mdx = "markdown" } })

-- Diagnostics: subtle inline text + float details on [d / ]d.
vim.diagnostic.config({
	severity_sort = true,
	virtual_text = { spacing = 2, source = "if_many", prefix = "●" },
	float = { source = "if_many" },
	underline = { severity = { min = vim.diagnostic.severity.WARN } },
	jump = {
		on_jump = function(_, bufnr) vim.diagnostic.open_float({ bufnr = bufnr, scope = "cursor", focus = false }) end,
	},
})
