local group = vim.api.nvim_create_augroup("dotfiles", { clear = true })
local function autocmd(event, opts)
	opts.group = group
	vim.api.nvim_create_autocmd(event, opts)
end

-- Enable Neovim built-in optional packages (:Undotree and :Cfilter).
pcall(vim.cmd.packadd, "nvim.undotree")
pcall(vim.cmd.packadd, "cfilter")

autocmd("TextYankPost", {
	desc = "Highlight yanked text",
	callback = function() (vim.hl.hl_op or vim.hl.on_yank)() end,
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

autocmd({ "FocusGained", "TermClose", "TermLeave" }, {
	desc = "Reload buffers changed outside Neovim (AI CLI, Git, terminal)",
	callback = function()
		if vim.fn.getcmdwintype() == "" then
			vim.cmd.checktime()
		end
	end,
})

autocmd("VimResized", {
	desc = "Equalize split sizes when terminal resizes",
	callback = function()
		local tab = vim.fn.tabpagenr()
		vim.cmd("tabdo wincmd =")
		vim.cmd("tabnext " .. tab)
	end,
})

autocmd("BufWritePre", {
	desc = "Create missing parent directories when saving a file",
	callback = function(event)
		if event.match:match("^%w%w+:[\\/][\\/]") then
			return
		end
		local file = vim.uv.fs_realpath(event.match) or event.match
		vim.fn.mkdir(vim.fn.fnamemodify(file, ":p:h"), "p")
	end,
})

autocmd("FileType", {
	desc = "Close helper and list windows with q",
	pattern = { "checkhealth", "help", "lspinfo", "man", "notify", "nvim-undotree", "qf", "startuptime" },
	callback = function(event)
		vim.bo[event.buf].buflisted = false
		vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = event.buf, silent = true, desc = "Close window" })
	end,
})
