-- 翻译默认用哪个模型：可选 "zhipu" 或 "deepseek"
local TRANSLATE_LLM = "deepseek"

local llm_configs = {
	zhipu = {
		provider = "openai",
		endpoint = "https://open.bigmodel.cn/api/paas/v4/chat/completions",
		model = "glm-4-flash", -- 也可改成你确认可用的 glm-4.7-flash
		api_key = vim.env.ZHIPU_API_KEY,
		timeout = 60,
	},
	deepseek = {
		provider = "openai",
		endpoint = "https://api.deepseek.com/chat/completions",
		model = "deepseek-chat",
		api_key = vim.env.DEEPSEEK_API_KEY_FANYI,
		timeout = 60,
	},
}

require("comment-translate").setup({
	target_language = "zh", -- 翻译目标语言
	translate_service = "llm", -- 翻译引擎：使用大语言模型

	-- 自动悬浮翻译配置
	hover = {
		enabled = true, -- 开启悬浮窗功能
		delay = 1500, -- 光标停留 1500 毫秒后触发
		auto = true, -- 开启自动触发
	},

	-- 缓存配置
	cache = {
		enabled = true,
		max_entries = 2000,
	},

	-- 快捷键配置
	keymaps = {
		hover = false,
		hover_manual = false,
		replace = "<leader>tr",
		toggle = "<leader>tt",
	},

	-- 大模型 (LLM) 接口配置
	llm = llm_configs[TRANSLATE_LLM],
})
