return {
	"Vigemus/iron.nvim",
	cmd = { "IronRepl", "IronRestart", "IronFocus", "IronHide" },
	keys = {
		{ "<leader>ir", "<cmd>IronRepl<cr>", desc = "Start REPL" },
		{ "<leader>if", "<cmd>IronFocus<cr>", desc = "Focus REPL" },
		{ "<leader>ih", "<cmd>IronHide<cr>", desc = "Hide REPL" },
		{ "<leader>is", "<cmd>IronSend<cr>", mode = "v", desc = "Send visual selection to REPL" },
		{ "<leader>il", "<cmd>IronSend<cr>j", desc = "Send line to REPL" },
		{ "<leader>ic", "<cmd>IronSend<cr><cmd>IronSend<cr>", desc = "Send paragraph to REPL" },
	},
	config = function()
		local iron = require("iron.core")
		local view = require("iron.view")
		iron.setup({
			config = {
				scratch_repl = true,
				repl_definition = {
					python = { command = { "ipython", "--no-autoindent" } },
					javascript = { command = { "node" } },
					typescript = { command = { "ts-node" } },
					lua = { command = { "lua" } },
					sh = { command = { "bash" } },
				},
				repl_filetype = function(bufnr, ft)
					return ft
				end,
			},
			keymaps = {
				toggle_repl = "<leader>it",
				restart_repl = "<leader>iR",
				send_motion = "<leader>is",
				visual_send = "<leader>is",
				send_file = "<leader>if",
				send_line = "<leader>il",
				send_paragraph = "<leader>ic",
				send_until_cursor = "<leader>iu",
				send_mark = "<leader>im",
				mark_motion = "<leader>im",
				mark_visual = "<leader>im",
				remove_mark = "<leader>id",
				cr = "<leader>i<cr>",
				interrupt = "<leader>i<space>",
				exit = "<leader>iq",
				clear = "<leader>ix",
			},
			highlight = { italic = true },
			ignore_blank_lines = true,
		})
		vim.api.nvim_create_autocmd("FileType", {
			pattern = "iron",
			callback = function()
				vim.keymap.set("n", "q", "<cmd>IronHide<cr>", { buffer = true, silent = true })
			end,
		})
	end,
}