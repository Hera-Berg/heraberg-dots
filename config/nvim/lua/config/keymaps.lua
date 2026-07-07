local map = vim.keymap.set

-- Save / quit / clear highlight
map("n", "<leader>w", ":w<CR>", { desc = "Save" })
map("n", "<leader>q", ":q<CR>", { desc = "Quit" })
map("n", "<leader>h", ":nohlsearch<CR>", { desc = "Clear highlights" })

-- Window navigation
map("n", "<C-h>", "<C-w>h")
map("n", "<C-j>", "<C-w>j")
map("n", "<C-k>", "<C-w>k")
map("n", "<C-l>", "<C-w>l")

-- Move selected lines
map("v", "J", ":m '>+1<CR>gv=gv", { desc = "Move selection down" })
map("v", "K", ":m '<-2<CR>gv=gv", { desc = "Move selection up" })

-- Indent and stay in visual mode
map("v", "<", "<gv")
map("v", ">", ">gv")

-- Splits
map("n", "<leader>sv", "<C-w>v", { desc = "Split vertical" })
map("n", "<leader>sh", "<C-w>s", { desc = "Split horizontal" })
map("n", "<leader>sc", "<C-w>c", { desc = "Close split" })
map("n", "<leader>so", "<C-w>o", { desc = "Close other splits" })

-- Resize splits
map("n", "<C-Up>", ":resize +2<CR>")
map("n", "<C-Down>", ":resize -2<CR>")
map("n", "<C-Left>", ":vertical resize -2<CR>")
map("n", "<C-Right>", ":vertical resize +2<CR>")

-- jk to exit insert mode
map("i", "jk", "<Esc>", { desc = "Exit insert mode" })

-- Disable plain 's' (prevents leader-s prefix fallthrough to substitute)
map("n", "s", "<Nop>")

-- File explorer
map("n", "<leader>ee", ":Neotree toggle<CR>", { desc = "Toggle explorer" })
map("n", "<leader>ef", ":Neotree focus<CR>", { desc = "Focus explorer" })

-- Telescope
map("n", "<leader>ff", ":Telescope find_files<CR>", { desc = "Find files" })
map("n", "<leader>fs", ":Telescope live_grep<CR>", { desc = "Find string" })
map("n", "<leader>fb", ":Telescope buffers<CR>", { desc = "Buffers" })
map("n", "<leader>fr", ":Telescope oldfiles<CR>", { desc = "Recent files" })
map("n", "<leader>fo", ":Telescope treesitter<CR>", { desc = "Symbols in file" })
