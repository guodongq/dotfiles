-- Copilot suggestions and CLI, via sidekick.nvim.
-- First run `:LspCopilotSignIn`, then `:checkhealth sidekick`.

local function ask()
	local Context = require("sidekick.cli.context")
	local context = Context.get()
	require("sidekick.util").exit_visual_mode()
	vim.ui.input({ prompt = "Ask Copilot (Enter = explain): " }, function(input)
		if not input then
			return
		end
		input = vim.trim(input)
		if input == "" then
			input = "Explain"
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
		require("sidekick.cli").send({
			name = "copilot",
			text = text or { { { input } } },
			focus = false,
			submit = true,
		})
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
	config = function(_, opts)
		require("sidekick").setup(opts)
		-- Copilot CLI enables bracketed paste; sidekick's default Terminal:submit()
		-- uses nvim_put("\r"), which sends a pasted newline instead of Enter.
		local Terminal = require("sidekick.cli.terminal")
		function Terminal:submit()
			local function wait_drain()
				if not self:is_running() then
					return
				end
				if #self.send_queue > 0 or not (self.timer and self.timer:is_active()) then
					return vim.defer_fn(wait_drain, 100)
				end
				vim.defer_fn(function()
					if self:is_running() then
						vim.api.nvim_chan_send(self.job, "\r")
					end
				end, 150)
			end
			vim.defer_fn(wait_drain, 100)
		end
	end,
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
			desc = "Ask Copilot (auto-submit)",
		},
		{
			"<leader>ac",
			function() require("sidekick.cli").toggle({ name = "copilot", focus = true }) end,
			desc = "Toggle Copilot CLI",
		},
	},
}
