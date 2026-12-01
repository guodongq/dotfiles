local function run(tags) require("overseer").run_task({ tags = tags, first = false }) end

return {
	"stevearc/overseer.nvim",
	cmd = { "OverseerRun", "OverseerShell", "OverseerToggle", "OverseerTaskAction" },
	opts = {
		dap = false, -- Enable preLaunchTask when nvim-dap loads.
		disable_template_modules = { "overseer.template.make", "overseer.template.npm", "overseer.template.vscode" },
		component_aliases = {
			default = { "on_exit_set_status", "on_complete_notify" },
		},
	},
	config = function(_, opts)
		local overseer = require("overseer")
		overseer.setup(opts)
		overseer.register_template(require("tasks.project"))
		overseer.register_template(require("tasks.vscode"))
	end,
	keys = {
		{ "<leader>tb", function() run({ "BUILD" }) end, desc = "Build or type-check project" },
		{ "<leader>tt", function() run({ "TEST" }) end, desc = "Test project" },
		{ "<leader>ta", function() run() end, desc = "Pick a project task" },
		{ "<leader>tl", "<cmd>OverseerToggle<cr>", desc = "Task list and output" },
		{
			"<leader>tr",
			function()
				local tasks = require("overseer").list_tasks({
					filter = function(task) return task.time_start ~= nil end,
					sort = function(a, b)
						if a.time_start == b.time_start then
							return a.id > b.id
						end
						return (a.time_start or 0) > (b.time_start or 0)
					end,
				})
				if not tasks[1] then
					vim.notify("No task to rerun", vim.log.levels.INFO)
				elseif tasks[1]:is_running() then
					vim.notify("The last task is still running", vim.log.levels.INFO)
				else
					tasks[1]:restart()
				end
			end,
			desc = "Rerun last task",
		},
	},
}
