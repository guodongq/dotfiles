-- Core editor keymaps. Plugin keymaps live alongside their specs in lua/plugins/.
local map = vim.keymap.set

-- General
map("n", "<Esc>", "<cmd>nohlsearch<cr>", { desc = "Clear search highlight" })
map("n", "gl", vim.diagnostic.open_float, { desc = "Line diagnostics" })
map("n", "]e", function() vim.diagnostic.jump({ count = 1, severity = vim.diagnostic.severity.ERROR }) end, {
	desc = "Next error",
})
map("n", "[e", function() vim.diagnostic.jump({ count = -1, severity = vim.diagnostic.severity.ERROR }) end, {
	desc = "Previous error",
})
map("n", "<leader>q", "<cmd>confirm qall<cr>", { desc = "Quit Neovim" })
map("n", "<leader>uu", "<cmd>Undotree<cr>", { desc = "Undo tree" })

-- Insert and terminal mode
map("i", "jk", "<Esc>")
map("i", "<C-l>", "<Right>", { desc = "Move right" })
map("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "Exit terminal mode" })

-- Windows (Neovim natively provides [b / ]b for buffers and [d / ]d for diagnostics)
map("n", "<C-h>", "<C-w>h", { desc = "Focus left window" })
map("n", "<C-j>", "<C-w>j", { desc = "Focus lower window" })
map("n", "<C-k>", "<C-w>k", { desc = "Focus upper window" })
map("n", "<C-l>", "<C-w>l", { desc = "Focus right window" })
map("n", "<C-Up>", "<cmd>resize +2<cr>", { desc = "Increase window height" })
map("n", "<C-Down>", "<cmd>resize -2<cr>", { desc = "Decrease window height" })
map("n", "<C-Left>", "<cmd>vertical resize -2<cr>", { desc = "Decrease window width" })
map("n", "<C-Right>", "<cmd>vertical resize +2<cr>", { desc = "Increase window width" })

-- Move by screen lines on wrapped text unless a count is given.
map({ "n", "x" }, "j", "v:count == 0 ? 'gj' : 'j'", { expr = true, silent = true })
map({ "n", "x" }, "k", "v:count == 0 ? 'gk' : 'k'", { expr = true, silent = true })

-- Editing
map("x", "p", "P", { desc = "Paste without yanking selection" })
map("x", "<", "<gv", { desc = "Indent left and reselect" })
map("x", ">", ">gv", { desc = "Indent right and reselect" })

-- Keep search matches centered; zv opens folds, which 'foldopen' skips in mappings.
for _, key in ipairs({ "n", "N", "*", "#", "g*", "g#" }) do
	map("n", key, key .. "zzzv")
end
