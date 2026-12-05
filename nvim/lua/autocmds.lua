local group = vim.api.nvim_create_augroup("dotfiles", { clear = true })
local function autocmd(event, opts)
	opts.group = group
	vim.api.nvim_create_autocmd(event, opts)
end

-- Enable Neovim 0.12's built-in :Undotree package.
pcall(vim.cmd.packadd, "nvim.undotree")

autocmd("TextYankPost", {
	desc = "Highlight yanked text",
	callback = function() vim.hl.on_yank() end,
})

autocmd("BufReadPost", {
	desc = "Restore the last cursor position",
	callback = function(event)
		local buf = event.buf
		local excluded = vim.list_contains({ "gitcommit", "gitrebase" }, vim.bo[buf].filetype)
		if buf ~= vim.api.nvim_get_current_buf() or vim.bo[buf].buftype ~= "" or excluded then
			return
		end
		local mark = vim.api.nvim_buf_get_mark(buf, '"')
		if mark[1] > 0 and mark[1] <= vim.api.nvim_buf_line_count(buf) then
			vim.api.nvim_win_set_cursor(0, mark)
		end
	end,
})

autocmd("TermOpen", {
	desc = "Start bare terminals in insert mode (Snacks handles its own)",
	callback = function(event)
		if event.buf == vim.api.nvim_get_current_buf() then
			vim.cmd.startinsert()
		end
	end,
})

autocmd({ "FocusGained", "TermClose", "TermLeave" }, {
	desc = "Reload buffers changed outside Neovim (AI CLI, Git, terminal)",
	callback = function()
		if vim.fn.getcmdwintype() == "" then
			vim.cmd.checktime()
		end
	end,
})

autocmd({ "BufWinEnter", "BufFilePost" }, {
	desc = "Show relative file path in winbar for file windows only",
	callback = function(event)
		local is_file = vim.bo[event.buf].buftype == "" and vim.api.nvim_buf_get_name(event.buf) ~= ""
		for _, win in ipairs(vim.fn.win_findbuf(event.buf)) do
			local is_float = vim.api.nvim_win_get_config(win).relative ~= ""
			vim.wo[win].winbar = (is_file and not is_float) and " %f %m%r" or ""
		end
	end,
})

autocmd("FileType", {
	desc = "Close read-only helper windows with q",
	pattern = { "checkhealth", "help", "man", "nvim-undotree" },
	callback = function(event)
		vim.bo[event.buf].buflisted = false
		vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = event.buf, silent = true, desc = "Close window" })
	end,
})

autocmd("FileType", {
	desc = "Show location lists, like the gO outline, on the right; q closes list windows",
	pattern = "qf",
	callback = function(event)
		vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = event.buf, desc = "Close list" })
		local win = vim.api.nvim_get_current_win()
		if vim.fn.win_gettype(win) == "loclist" and not vim.w[win].sidebar then
			vim.w[win].sidebar = true
			vim.cmd.wincmd("L")
			vim.api.nvim_win_set_width(win, 40)
			vim.wo[win].winfixwidth = true
		end
	end,
})
