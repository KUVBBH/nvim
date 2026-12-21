-- 默认使用的适配器
local MODEL = "deepseek"

-- 加载自定义模块
local rules = require("CodeCompanion-config.rules")
local adapters_mod = require("CodeCompanion-config.adapters")
local http_adapters = adapters_mod.http
local prompt_library = require("CodeCompanion-config.prompts").library

-- 获取当前默认适配器配置
local cfg = adapters_mod.configs[MODEL]

-- 校验 endpoint
if not cfg or not cfg.endpoint then
	vim.notify(("未找到有效的 %s 配置"):format(MODEL), vim.log.levels.ERROR, { title = "CodeCompanion" })
	return
end

-- 校验 api_key
if not cfg.api_key then
	vim.notify(
		("环境变量中缺少 %s 的 api_key，请求会失败"):format(MODEL),
		vim.log.levels.WARN,
		{ title = "CodeCompanion" }
	)
end

-- 构造规则表并收集"自动注入"的规则名，用于欢迎语
-- （规则库 250+ 条仅用于 /rules 选择，不在欢迎语里罗列）
local rule_table = rules.build_table()
local rule_names = {}
for _, path in ipairs(rules.files()) do
	table.insert(rule_names, vim.fn.fnamemodify(path, ":t:r"))
end
table.sort(rule_names)

-- 初始化 CodeCompanion
require("codecompanion").setup({
	opts = { language = "Chinese", log_level = "WARN" },
	rules = rule_table,
	interactions = {
		chat = {
			adapter = MODEL,
			opts = { system_prompt = rules.build_system_prompt },
			tools = {
				opts = {
					system_prompt = { enabled = true },
					-- 默认预加载文件工具组及常用工具，避免需要命令/联网时无工具可用
					default_tools = { "files", "run_command", "get_diagnostics" },
					-- ask 模式：写入类工具仍走 diff 确认
					approval_mode = "ask",
				},
				-- 只读查看类工具免确认
				read_file = { opts = { require_approval_before = false } },
				grep_search = { opts = { require_approval_before = false } },
			},
		},
		inline = { adapter = MODEL },
		shared = {},
	},
	adapters = { http = http_adapters },
	display = {
		chat = {
			window = { layout = "float", width = 0.9, height = 0.85, border = "rounded" },
			intro_message = #rule_names > 0 and "已加载规则 :\n" .. table.concat(rule_names, ",\n") .. "\n"
				or "Welcome to CodeCompanion! Press ? for options",
		},
	},
	prompt_library = prompt_library,
	extensions = {},
})

-- ============================================================
-- 按键提示汉化：只替换 description，不动按键、回调和原有配置
-- ============================================================
local desc_zh = {
	["Change adapter and model"] = "切换适配器与模型",
	["Show debug info for the chat"] = "显示聊天调试信息",
	["Remove rules from the chat"] = "从聊天中移除规则",
	["Open the file path under the cursor"] = "打开光标下的文件路径",
	["Toggle the system prompt on/off"] = "开关系统提示词",
	["Show Copilot usage statistics"] = "显示 Copilot 使用统计",
	["Reset cached tool approvals"] = "重置已缓存的工具审批",
	["Choose the mode for approving tool calls"] = "选择工具调用的批准模式",
	["Yank code from the last codeblock"] = "复制上一个代码块",
	["+Insert an empty codeblock"] = "插入空代码块",
	["Insert an empty codeblock"] = "插入空代码块",
	["+Regenerate the last response"] = "重新生成上一次回复",
	["Regenerate the last response"] = "重新生成上一次回复",
	["Always accept"] = "总是接受",
	["Accept"] = "接受",
	["Reject"] = "拒绝",
	["Cancel"] = "取消",
	["View"] = "查看",
	["Send message"] = "发送消息",
	["Stop"] = "停止生成",
	["Close"] = "关闭窗口",
	["Clear chat"] = "清空聊天",
	["Open in system"] = "用系统应用打开",
	["Jump to file"] = "跳转到文件",
	["Jump to declaration"] = "跳转到声明",
	["Previous word end"] = "上一个单词末尾",
	["Start of line"] = "行首",
	["Last insert position"] = "上次插入位置",
	["Select next match"] = "选中下一个匹配项",
	["Select previous match"] = "选中上一个匹配项",
}

-- 递归遍历配置表，只替换匹配到的按键提示文字
local function localize_descriptions(tbl)
	if type(tbl) ~= "table" then
		return
	end
	for _, v in pairs(tbl) do
		if type(v) == "table" then
			if type(v.description) == "string" and desc_zh[v.description] then
				v.description = desc_zh[v.description]
			end
			localize_descriptions(v)
		end
	end
end

-- 在 setup 之后、加载 help 浮窗之前替换提示
local ok, cc_config = pcall(require, "codecompanion.config")
if ok then
	localize_descriptions(cc_config)
end

-- 聊天窗口内的 @ / # / 速查浮窗
require("CodeCompanion-help")
