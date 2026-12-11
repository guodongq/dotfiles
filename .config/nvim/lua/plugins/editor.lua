local function statusline_active()
	local sl = require("mini.statusline")
	local mode, mode_hl = sl.section_mode({ trunc_width = 60 })

	local git = ""
	if not sl.is_truncated(50) and vim.b.minigit_summary_string and vim.b.minigit_summary_string ~= "" then
		git = " " .. vim.b.minigit_summary_string
	end
	local diff = ""
	if not sl.is_truncated(70) and vim.b.minidiff_summary_string and vim.b.minidiff_summary_string ~= "" then
		diff = vim.b.minidiff_summary_string
	end

	local filename = "[No Name]"
	if vim.bo.buftype == "terminal" then
		filename = "%t"
	elseif vim.api.nvim_buf_get_name(0) ~= "" then
		local path = vim.fn.expand("%:~:.")
		if sl.is_truncated(90) or #path > 45 then
			local parent = vim.fn.fnamemodify(path, ":h:t")
			local name = vim.fn.fnamemodify(path, ":t")
			path = (parent ~= "." and parent ~= "") and (parent .. "/" .. name) or name
		end
		filename = path:gsub("%%", "%%%%")
		if vim.bo.modified then
			filename = filename .. " [+]"
		elseif vim.bo.readonly or not vim.bo.modifiable then
			filename = filename .. " [RO]"
		end
	end

	local diagnostics = ""
	if not vim.diagnostic.is_enabled or vim.diagnostic.is_enabled({ bufnr = 0 }) then
		local counts = vim.diagnostic.count(0)
		local parts = {}
		local severities = {
			{ vim.diagnostic.severity.ERROR, "StatusLineDiagError", "" },
			{ vim.diagnostic.severity.WARN, "StatusLineDiagWarn", "" },
			{ vim.diagnostic.severity.INFO, "StatusLineDiagInfo", "" },
			{ vim.diagnostic.severity.HINT, "StatusLineDiagHint", "󰌵" },
		}
		for _, s in ipairs(severities) do
			local n = counts[s[1]]
			if n and n > 0 then
				table.insert(parts, string.format("%%#%s#%s %d", s[2], s[3], n))
			end
		end
		if #parts > 0 then
			diagnostics = table.concat(parts, " ") .. "%#MiniStatuslineFilename#"
		end
	end

	local fileinfo = ""
	if vim.bo.filetype ~= "" and vim.bo.buftype == "" then
		local icon = MiniIcons.get("filetype", vim.bo.filetype)
		fileinfo = icon .. " " .. vim.bo.filetype
		if not sl.is_truncated(80) then
			local clients = {}
			for _, client in ipairs(vim.lsp.get_clients({ bufnr = 0 })) do
				if client.name ~= "copilot" then
					table.insert(clients, client.name)
				end
			end
			if #clients > 0 then
				fileinfo = fileinfo .. " · " .. table.concat(clients, ", ")
			end
		end
	end

	local search = sl.section_searchcount({ trunc_width = 50 })
	return sl.combine_groups({
		{ hl = mode_hl, strings = { mode } },
		{ hl = "MiniStatuslineDevinfo", strings = { git, diff } },
		"%<",
		{ hl = "MiniStatuslineFilename", strings = { filename } },
		"%=",
		{ hl = "MiniStatuslineFilename", strings = { diagnostics, search } },
		{ hl = "MiniStatuslineFileinfo", strings = { fileinfo } },
		{ hl = mode_hl, strings = { "%l:%v %p%%" } },
	})
end

-- Editor: syntax, autopairs, Git diff, statusline and completion.
return {
	-- Treesitter: highlighting, code-block injections and folds (Nvim 0.12 provides an/in selection).
	{
		"nvim-treesitter/nvim-treesitter",
		branch = "main",
		lazy = false,
		build = ":TSUpdate",
		config = function()
			local treesitter = require("nvim-treesitter")
			vim.api.nvim_create_autocmd("FileType", {
				group = vim.api.nvim_create_augroup("treesitter-highlight", { clear = true }),
				callback = function(event)
					local lang = vim.treesitter.language.get_lang(event.match) or event.match
					if vim.treesitter.language.add(lang) then
						vim.treesitter.start(event.buf, lang)
					elseif vim.list_contains(treesitter.get_available(), lang) then
						local highlight = vim.schedule_wrap(function() pcall(vim.treesitter.start, event.buf, lang) end)
						treesitter.install(lang):await(highlight)
					end
				end,
			})
		end,
	},

	-- Treesitter textobjects (provides @function/@class queries for mini.ai, Sidekick and jump motions)
	{
		"nvim-treesitter/nvim-treesitter-textobjects",
		branch = "main",
		lazy = false,
		dependencies = { "nvim-treesitter/nvim-treesitter" },
		opts = { move = { set_jumps = true } },
		keys = {
			{
				"]f",
				function()
					require("nvim-treesitter-textobjects.move").goto_next_start("@function.outer", "textobjects")
				end,
				mode = { "n", "x", "o" },
				desc = "Next function",
			},
			{
				"[f",
				function()
					require("nvim-treesitter-textobjects.move").goto_previous_start("@function.outer", "textobjects")
				end,
				mode = { "n", "x", "o" },
				desc = "Previous function",
			},
			{
				"]c",
				function() require("nvim-treesitter-textobjects.move").goto_next_start("@class.outer", "textobjects") end,
				mode = { "n", "x", "o" },
				desc = "Next class",
			},
			{
				"[c",
				function()
					require("nvim-treesitter-textobjects.move").goto_previous_start("@class.outer", "textobjects")
				end,
				mode = { "n", "x", "o" },
				desc = "Previous class",
			},
		},
	},

	-- Sticky function/class header at the top of the window
	{
		"nvim-treesitter/nvim-treesitter-context",
		event = { "BufReadPost", "BufNewFile" },
		opts = { max_lines = 3 },
	},

	-- Fast in-screen jump (`s` jump, `S` Treesitter node selection)
	{
		"folke/flash.nvim",
		event = "VeryLazy",
		opts = {},
		keys = {
			{ "s", mode = { "n", "x", "o" }, function() require("flash").jump() end, desc = "Flash jump" },
			{ "S", mode = { "n", "x", "o" }, function() require("flash").treesitter() end, desc = "Flash Treesitter" },
		},
	},

	-- mini.nvim: textobjects, surround, autopairs, icons, Git branch/diff and statusline
	{
		"nvim-mini/mini.nvim",
		lazy = false,
		keys = {
			{ "<leader>gd", function() require("mini.diff").toggle_overlay(0) end, desc = "Toggle inline diff" },
		},
		config = function()
			local ai = require("mini.ai")
			ai.setup({
				custom_textobjects = {
					f = ai.gen_spec.treesitter({ a = "@function.outer", i = "@function.inner" }),
					c = ai.gen_spec.treesitter({ a = "@class.outer", i = "@class.inner" }),
				},
			})
			require("mini.surround").setup({
				-- Use `gs*` so `s` stays free for flash.nvim.
				mappings = {
					add = "gsa",
					delete = "gsd",
					find = "gsf",
					find_left = "gsF",
					highlight = "gsh",
					replace = "gsr",
				},
			})
			require("mini.pairs").setup()
			require("mini.icons").setup()
			require("mini.icons").mock_nvim_web_devicons()
			require("mini.git").setup()
			require("mini.diff").setup()
			require("mini.statusline").setup({ content = { active = statusline_active } })
		end,
	},

	-- Project-wide search and replace
	{
		"MagicDuck/grug-far.nvim",
		cmd = "GrugFar",
		keys = {
			{ "<leader>ss", function() require("grug-far").open({ transient = true }) end, desc = "Search & replace" },
			{
				"<leader>ss",
				function() require("grug-far").with_visual_selection({ transient = true }) end,
				mode = "x",
				desc = "Search & replace selection",
			},
		},
		opts = {},
	},

	-- Completion
	{
		"saghen/blink.cmp",
		version = "1.*",
		event = { "InsertEnter", "CmdlineEnter" },
		opts = {
			keymap = {
				["<CR>"] = { "accept", "fallback" },
				-- Snippet jump, Sidekick NES, native inline completion, then a literal <Tab>.
				["<Tab>"] = {
					"snippet_forward",
					function() return require("sidekick").nes_jump_or_apply() end,
					function() return vim.lsp.inline_completion.get() end,
					"fallback",
				},
			},
			completion = { documentation = { auto_show = true } },
			signature = { enabled = true },
		},
	},
}
