vim.opt.expandtab = true
vim.opt.tabstop = 2
vim.opt.softtabstop = 2
vim.opt.shiftwidth = 2

vim.g.mapleader = " "
vim.g.background = "light"
vim.opt.swapfile = false
vim.wo.number = true
vim.wo.relativenumber = true
vim.opt.laststatus = 3
vim.opt.wildignorecase = true
vim.opt.ignorecase = true
vim.opt.smartcase = true

-- Center when half up and down
vim.keymap.set("n", "<C-d>", "<C-d>zz", { noremap = true, silent = true })
vim.keymap.set("n", "<C-u>", "<C-u>zz", { noremap = true, silent = true })

-- Navigate vim panes better (tmux navigation plugin handles C-h/j/k/l with fallback)
vim.keymap.set("n", "<leader>h", ":nohlsearch<CR>", { noremap = true, silent = true })
vim.keymap.set("i", "jj", "<Esc>", { noremap = true, silent = true })
vim.keymap.set("n", "tk", ":blast<CR>", { noremap = true, silent = true })
vim.keymap.set("n", "tj", ":bfirst<CR>", { noremap = true, silent = true })
vim.keymap.set("n", "th", ":bprev<CR>", { noremap = true, silent = true })
vim.keymap.set("n", "tl", ":bnext<CR>", { noremap = true, silent = true })
vim.keymap.set("n", "td", ":bdelete<CR>", { noremap = true, silent = true })
vim.keymap.set("n", "vs", ":vsplit<CR>", { noremap = true, silent = true })
vim.keymap.set("n", "<A-n>", ":set relativenumber! number!<CR>", { noremap = true, silent = true })
vim.keymap.set("v", "<C-y>", '"+y', { noremap = true, silent = true })
vim.keymap.set("n", "<leader>r", ":%s///g<Left><Left><Left>", { noremap = true, silent = true })
vim.keymap.set("n", "<leader>z", ":ZenMode<CR>", { noremap = true, silent = true })

-- Diagnostic keymaps
vim.keymap.set("n", "[d", vim.diagnostic.goto_prev, { noremap = true, silent = true, desc = "Prev diagnostic" })
vim.keymap.set("n", "]d", vim.diagnostic.goto_next, { noremap = true, silent = true, desc = "Next diagnostic" })
vim.keymap.set("n", "<leader>e", vim.diagnostic.open_float, { noremap = true, silent = true, desc = "Show diagnostic" })
vim.keymap.set("n", "<leader>q", vim.diagnostic.setloclist, { noremap = true, silent = true, desc = "Diagnostic quickfix" })