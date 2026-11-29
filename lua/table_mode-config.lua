local M = {}

function M.setup()
	-- <leader>tm 切换表格模式开关
	vim.keymap.set("n", "<leader>tm", "<cmd>TableModeToggle<CR>", { desc = "切换表格模式" })

	-- <leader>tr 强制重新对齐当前表格（表格乱了的时候用）
	vim.keymap.set("n", "<leader>tr", "<cmd>TableModeRealign<CR>", { desc = "重新对齐表格" })
end

return M
