local M = {}

-- 空消息过滤（zhipu 需要，deepseek 不需要）
local function form_parameters_guard(self, params, messages)
	params.model = self.schema.model.default
	local cleaned = {}
	for _, msg in ipairs(messages or {}) do
		if msg.content and msg.content ~= "" then
			table.insert(cleaned, msg)
		end
	end
	params.messages = (#cleaned > 0) and cleaned or { { role = "user", content = "hi" } }
	return params
end

-- 原 ai-list.lua 中的 codecompanion 配置迁到这里
M.configs = {
	zhipu = {
		formatted_name = "Zhipu GLM",
		base = "openai_compatible",
		endpoint = "https://open.bigmodel.cn/api/paas/v4",
		model = "glm-4.7-flash",
		models = { "glm-4.7-flash" },
		api_key = vim.env.ZHIPU_API_KEY,
		handlers = { form_parameters = form_parameters_guard },
	},
	deepseek = {
		formatted_name = "DeepSeek",
		base = "deepseek",
		endpoint = "https://api.deepseek.com",
		model = "deepseek-v4-flash", -- 默认使用最新的 flash 模型
		models = { "deepseek-v4-flash", "deepseek-v4-pro" }, -- 可切换的模型列表
		api_key = vim.env.DEEPSEEK_API_KEY,
	},
}

-- 工厂：根据内置 configs 生成 adapter
local function make_adapter(name)
	return function()
		local cfg = assert(M.configs[name], "未知 adapter: " .. name)

		local choices = {}
		for _, m in ipairs(cfg.models or { cfg.model }) do
			choices[m] = { opts = {} }
		end

		local spec = {
			formatted_name = cfg.formatted_name,
			url = "${url}/chat/completions",
			env = { url = cfg.endpoint, api_key = cfg.api_key },
			schema = {
				model = {
					default = cfg.model,
					choices = choices,
				},
			},
		}

		if cfg.handlers then
			spec.handlers = cfg.handlers
		end

		return require("codecompanion.adapters").extend(cfg.base, spec)
	end
end

M.http = {
	zhipu = make_adapter("zhipu"),
	deepseek = make_adapter("deepseek"),
}

return M
