return {
	"nvim-treesitter/nvim-treesitter",
	build = ":TSUpdate",
	event = { "BufReadPost", "BufNewFile" },
	opts = {
		ensure_installed = {
			"lua",
			"python",
			"javascript",
			"typescript",
			"bash",
			"markdown",
			"markdown_inline",
			"html",
			"css",
			"json",
			"yaml",
			"toml",
			"vim",
			"vimdoc",
			"regex",
		},
		highlight = { enable = true },
		indent = { enable = true },
		incremental_selection = {
			enable = true,
			keymaps = {
				init_selection = "<C-space>",
				node_incremental = "<C-space>",
				scope_incremental = false,
				node_decremental = "<bs>",
			},
		},
	},
	config = function(_, opts)
		require("nvim-treesitter.config").setup(opts)
	end,
}