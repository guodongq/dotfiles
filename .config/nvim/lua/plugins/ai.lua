-- Copilot suggestions and CLI, via sidekick.nvim.
-- First run `:LspCopilotSignIn`, then `:checkhealth sidekick`.

local function ask()
	local Context = require("sidekick.cli.context")
	local context = Context.get()
	require("sidekick.util").exit_visual_mode()
	vim.ui.input({ prompt = "AI prompt: " }, function(input)
		if not input or vim.trim(input) == "" then
			return
		end
		local has_ctx = false
		for name in input:gmatch("{([%w_|]+)}") do
			if Context.fn(name:match("^[^|]+")) then
				has_ctx = true
				break
			end
		end
		local text
		if has_ctx then
			_, text = context:render({ msg = input })
		else
			local _, this = context:render({ msg = "{this}" })
			text = { { { input } } }
			if this then
				vim.list_extend(text, this)
			end
		end
		require("sidekick.cli").send({ text = text or { { { input } } } })
	end)
end

return {
	"folke/sidekick.nvim",
	event = "VeryLazy", -- load early so suggestions show up before the first keypress
	opts = {
		cli = {
			mux = { backend = "tmux", enabled = true },
		},
	},
	keys = {
		{
			"<tab>",
			function() return require("sidekick").nes_jump_or_apply() and "" or "<Tab>" end,
			expr = true,
			desc = "Sidekick: Goto/Apply Next Edit Suggestion",
		},
		{
			"<leader>aa",
			ask,
			mode = { "n", "x" },
			desc = "AI ask (custom prompt)",
		},
		{
			"<leader>ac",
			function() require("sidekick.cli").toggle({ name = "copilot", focus = true }) end,
			desc = "Copilot CLI",
		},
		{
			"<leader>ap",
			function() require("sidekick.cli").prompt() end,
			mode = { "n", "x" },
			desc = "AI prompt / context",
		},
	},
}
