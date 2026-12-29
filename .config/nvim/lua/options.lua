-- Leaders must be set before lazy.nvim loads plugin keymaps.
vim.g.mapleader = " "
vim.g.maplocalleader = " "
vim.g.autoformat = true -- toggled via <leader>uf

-- Appearance
vim.o.termguicolors = true
vim.o.number = true
vim.o.cursorline = true
vim.o.signcolumn = "yes"
vim.o.breakindent = true
vim.o.linebreak = true
vim.o.smoothscroll = true
vim.o.scrolloff = 10
vim.o.winborder = "rounded"
vim.o.laststatus = 3 -- single global statusline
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
vim.o.jumpoptions = "view"
vim.o.spelllang = "en_us,cjk"

-- Search: ignore case unless the pattern contains capitals.
vim.o.ignorecase = true
vim.o.smartcase = true
vim.o.inccommand = "split"

-- Windows and Treesitter folds (open by default)
vim.o.splitright = true
vim.o.splitbelow = true
vim.o.foldmethod = "expr"
vim.o.foldexpr = "v:lua.vim.treesitter.foldexpr()"
vim.o.foldtext = "" -- keep Treesitter syntax highlighting on folded lines
vim.o.foldlevel = 99

-- Diagnostics & native inline completion
vim.diagnostic.config({
	severity_sort = true,
	signs = {
		text = {
			[vim.diagnostic.severity.ERROR] = "",
			[vim.diagnostic.severity.WARN] = "",
			[vim.diagnostic.severity.INFO] = "",
			[vim.diagnostic.severity.HINT] = "󰌵",
		},
	},
	virtual_text = { spacing = 2, source = "if_many", prefix = "●" },
	float = { source = "if_many" },
	underline = { severity = { min = vim.diagnostic.severity.WARN } },
})
vim.lsp.inline_completion.enable()
