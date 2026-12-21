local M = {}

M.base_rules_dir = vim.fn.stdpath("config") .. "/rules/基础规则"
M.library_rules_dir = vim.fn.stdpath("config") .. "/rules/规则"
M.rules_dir = M.base_rules_dir

local force_rule = "【CRITICAL INSTRUCTION - HIGHEST PRIORITY】：无论任务复杂程度如何"
	.. "（包括编写长代码），你的最终回复必须以【📋 任务进度】报告结尾\n"
	.. "（包含已完成、待办、当前状态）。"
	.. "需要读写文件或执行命令时必须直接调用工具，不要只输出计划或代码块；"
	.. "回复保持简短精炼。"
	.. "以上规则，必须严格无条件执行！\n\n"

local function glob_md(dir)
	local files = vim.fn.glob(dir .. "/*.md*", false, true)
	table.sort(files)
	return files
end

-- 自动注入用：只扫描 基础规则/
function M.files()
	return glob_md(M.base_rules_dir)
end

-- /rules 选择器用：基础规则 + 规则库（规则库永不自动注入）
function M.library_files()
	local files = {}
	for _, p in ipairs(glob_md(M.base_rules_dir)) do
		table.insert(files, p)
	end
	for _, p in ipairs(glob_md(M.library_rules_dir)) do
		table.insert(files, p)
	end
	return files
end

-- 读取 frontmatter 中的 alwaysApply，false 时跳过自动注入
local function is_auto_injected(content)
	local normalized = content:gsub("\r\n", "\n")
	local frontmatter = normalized:match("^%-%-%-\n(.-)\n%-%-%-\n")
	if not frontmatter then
		return true
	end
	local value = frontmatter:match("alwaysApply:%s*([^\n]+)")
	if not value then
		return true
	end
	return vim.trim(value):lower() ~= "false"
end

local function read_rule_files()
	local parts, names = {}, {}

	for _, path in ipairs(M.files()) do
		local f = io.open(path, "r")
		if f then
			local content = f:read("*a")
			f:close()
			if is_auto_injected(content) then
				local name = vim.fn.fnamemodify(path, ":t:r")
				table.insert(names, name)
				table.insert(parts, ("--- %s ---\n%s"):format(name, content))
			end
		end
	end

	return parts, names
end

-- 供 /rules 选择器使用：每个规则文件一条记录
-- 注意：规则库（规则/）仅在此处登记，自动注入只读 基础规则/
function M.build_table()
	local rules = {
		-- 规则内容已由 build_system_prompt 注入，这里不再 autoload，避免重复占用 token
		opts = { chat = { autoload = {} } },
	}

	for _, path in ipairs(M.library_files()) do
		local name = vim.fn.fnamemodify(path, ":t:r")
		rules[name] = {
			description = "自定义规则: " .. name,
			files = { path },
		}
	end

	return rules
end

function M.build_system_prompt(ctx)
	local parts = read_rule_files()
	local custom = #parts > 0 and (table.concat(parts, "\n\n") .. "\n\n") or ""

	local env = (
		"\n\n## Environment\n- OS: %s\n- Neovim: %s\n- Date: %s\n- CWD: %s"
		.. "\n- Project: %s\n- Adapter: %s\n- Lang: %s"
	):format(
		ctx.os,
		ctx.nvim_version,
		ctx.date,
		ctx.cwd,
		ctx.project_root or "none",
		ctx.adapter and ctx.adapter.name or "unknown",
		ctx.language
	)

	return force_rule .. custom .. ctx.default_system_prompt .. env
end

return M
