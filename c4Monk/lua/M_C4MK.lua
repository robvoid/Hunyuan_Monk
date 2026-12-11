-- 混元武僧 v5.1 · 技能点面板
-- 版面在 c4mksp.menu；本文件负责账本、加点规则、页面开关。
-- 依赖：EEex v1.3.1（Infinity_PushMenu / EEex_Sprite_*LocalInt / EEex_Action_* / EEex_Key_*）
-- 语法约束：必须同时能在 Lua 5.2.4 与 LuaJIT 2.1(5.1) 下运行 —— 不用 goto / 整除 / 位运算 / table.unpack。

-- 没有用 InfinityLoader.exe 启动时 EEex 不活动，直接退出（M___EEex.lua 也会先报错）
if EEex_Active == false then return end

C4MK_MenuName = "C4MonkSp_Menu"
C4MK_IsOpen   = false
C4MK_Sprite   = nil      -- 页面锁定的角色（开页时定格，避免串号）
C4MK_Summary  = ""
C4MK_ClosedAt = nil      -- 关闭时刻（os.time），用于 2 秒内不重复弹回
C4MK_View     = {}       -- 渲染缓存：id -> { text, tip, can }（引擎每帧读这里，不读引擎）
C4MK_PendingPop = false  -- 会话销毁时置位：残栈留到下一个安全时机（首次按键/开页）再收

-- 调试开关（发布版全部关闭）
--   C4MK_DEBUG     = true  消息栏/控制台打 [C4MK] 面包屑，并跑 C4MK_Open 里的 SetArea 探针
--   C4MK_DEBUG_KEY = true  注册 K 键开关面板（正式入口是先天能力「技能学习」）
C4MK_DEBUG = false
C4MK_DEBUG_KEY = false
function C4MK_Dbg(msg)
	if not C4MK_DEBUG then return end
	local line = "[C4MK] " .. tostring(msg)
	if Infinity_DisplayString then pcall(Infinity_DisplayString, line) end
	pcall(print, line)
end

-- v5.0 记账模型（只有一个点数变量）：
--   c4mkspg = 已发放总数的高水位，由 CLAB 在偶数级 Set 成 i/2（只增不减 → 漏发的级会被下一级补齐）
--   剩余点数 = c4mkspg - 已花费，纯派生值，不落盘 → 不存在"点数记错"
C4MK_GRANTED_VAR = "c4mkspg"

-- 当前时间（秒）。没有 os.time 时返回 0，此时不做"刚关闭"抑制
function C4MK_Now()
	if os and os.time then
		local ok, t = pcall(os.time)
		if ok and type(t) == "number" then return t end
	end
	return 0
end

local function loc(sprite, name)
	if not sprite then return 0 end
	return EEex_Sprite_GetLocalInt(sprite, name)
end

local function repeat_str(s, n)
	local out = ""
	for i = 1, n do out = out .. s end
	return out
end

-- 按显示宽度折行：ASCII 记 1，UTF-8 多字节字符（中文）记 2。
-- 英文优先回退到本行最后一个空格，避免从单词中间断开；中文没有空格，照旧硬折。
-- 不用 utf8 库，LuaJIT(5.1) 没有；也不用 goto。
function C4MK_Wrap(text, maxw)
	local out = {}
	local line = {}      -- { ch, w }
	local linew = 0

	local function emit()
		local s = {}
		for k = 1, #line do s[k] = line[k][1] end
		out[#out + 1] = table.concat(s)
	end

	local i, n = 1, #text
	while i <= n do
		local b = text:byte(i)
		local len = 1
		if b >= 0xF0 then len = 4
		elseif b >= 0xE0 then len = 3
		elseif b >= 0xC0 then len = 2 end
		local ch = text:sub(i, i + len - 1)
		i = i + len

		if ch == "\n" then
			emit()
			out[#out + 1] = "\n"
			line = {}
			linew = 0
		else
			local w = (len == 1) and 1 or 2
			if linew + w > maxw and #line > 0 then
				local cut = nil
				for k = #line, 1, -1 do
					if line[k][1] == " " then cut = k break end
				end
				if cut and cut > 1 then
					local carry = {}
					for k = cut + 1, #line do carry[#carry + 1] = line[k] end
					local head = {}
					for k = 1, cut - 1 do head[#head + 1] = line[k] end
					line = head
					linew = 0
					for k = 1, #line do linew = linew + line[k][2] end
					emit()
					out[#out + 1] = "\n"
					line = carry
					linew = 0
					for k = 1, #line do linew = linew + line[k][2] end
				else
					emit()
					out[#out + 1] = "\n"
					line = {}
					linew = 0
				end
			end
			line[#line + 1] = { ch, w }
			linew = linew + w
		end
	end
	emit()
	return table.concat(out)
end

----------------------------------------------------------------------
-- 技能线定义（变量名全部 ≤8 字符，避开 resource 字段的长度限制）
--   name 只是兜底；正常情况下显示 M_C4MKT.lua 里注入的 tra 文本
--   kind: fist    七条拳法，无前置，每条 5 级
--         body    身法，第 n 级需要角色等级 >= 6n（等价于已发放 >= 3n）
--         hla     高等身法，来自 HLA（AP_C4MKBDX），不消耗点数、不可点
--         mental  心法，第 n 条需要角色等级 >= 8(n-1)（等价于已发放 >= 4(n-1)）
----------------------------------------------------------------------

C4MK_LINES = {
	{ id = "body",  name = "Hunyuan Movement Arts", var = "c4mkbd",  max = 5, kind = "body" },
	{ id = "bodyx", name = "Greater Movement",      var = "c4mkbdx", max = 1, kind = "hla"  },
	{ id = "m1", name = "Wave-Treading Step", var = "c4mkm1", max = 1, kind = "mental", idx = 1 },
	{ id = "m2", name = "Cloudform Art",      var = "c4mkm2", max = 1, kind = "mental", idx = 2 },
	{ id = "m3", name = "Five Qi Convergence", var = "c4mkm3", max = 1, kind = "mental", idx = 3 },
	{ id = "m4", name = "Focused Essence",    var = "c4mkm4", max = 1, kind = "mental", idx = 4 },
	{ id = "f1", name = "Ice Soul", var = "c4mkf1", max = 5, kind = "fist", idx = 1 },
	{ id = "f2", name = "Blazing Flame", var = "c4mkf2", max = 5, kind = "fist", idx = 2 },
	{ id = "f3", name = "Thunder Peal", var = "c4mkf3", max = 5, kind = "fist", idx = 3 },
	{ id = "f4", name = "Bone Erosion", var = "c4mkf4", max = 5, kind = "fist", idx = 4 },
	{ id = "f5", name = "Iron Cleave", var = "c4mkf5", max = 5, kind = "fist", idx = 5 },
	{ id = "f6", name = "Heart Piercer", var = "c4mkf6", max = 5, kind = "fist", idx = 6 },
	{ id = "f7", name = "Wind Flurry", var = "c4mkf7", max = 5, kind = "fist", idx = 7 },
}

C4MK_BY_ID = {}
for i = 1, #C4MK_LINES do C4MK_BY_ID[C4MK_LINES[i].id] = C4MK_LINES[i] end

function C4MK_Line(id) return C4MK_BY_ID[id] end

----------------------------------------------------------------------
-- 文本（strref 由 WeiDU 注入 M_C4MKT.lua；未注入时退回上面的内置名称）
----------------------------------------------------------------------

local function txt(key)
	local tbl = C4MK_TXT
	if type(tbl) ~= "table" then return nil end
	local ref = tonumber(tbl[key])
	if not ref then return nil end
	return Infinity_FetchString(ref)
end

function C4MK_Name(line)
	return txt("name_" .. line.id) or line.name
end

----------------------------------------------------------------------
-- 面板 UI 文本（同样来自 tra 的 strref；C4MK_UI_FALLBACK 是英文兜底）
--   .menu 的 text lua 每帧读 C4MK_Lbl：只许查缓存，不许调引擎。
----------------------------------------------------------------------

local UI_TEXT_KEYS = {
	"title", "close", "sec_body", "sec_mind", "sec_fist",
	"summary", "summary_empty", "learned", "unlearned", "req_level",
	"full", "next_plain", "next_locked", "next_met", "cannot",
	"hla_by", "hla_hint", "no_target", "hla_only", "maxed",
	"no_points", "need_level", "pip_on", "pip_off",
}

C4MK_UI_FALLBACK = {
	title = "Hunyuan Monk · Skill Points",
	close = "Close",
	sec_body = "〔Movement Arts〕",
	sec_mind = "〔Inner Arts〕",
	sec_fist = "〔Fist Arts〕",
	summary = "%d left · %d / %d spent",
	summary_empty = "0 left · 0 / 0 spent",
	learned = "Learned",
	unlearned = "Unlearned",
	req_level = "Requires level %d",
	full = "Fully trained.",
	next_plain = "Next rank: 1 point (rank %d)",
	next_locked = "Next rank: 1 point (rank %d, requires character level %d)",
	next_met = "Next rank: 1 point (rank %d, level requirement met)",
	cannot = "Cannot add yet: %s",
	hla_by = "Granted by an HLA; costs no skill points.",
	hla_hint = "Choose \"Greater Movement\" from the HLA list to learn it.",
	no_target = "No target character",
	hla_only = "Greater Movement is granted by an HLA",
	maxed = "Already at maximum rank",
	no_points = "Not enough skill points",
	need_level = "Requires character level %d",
	-- 英文 UI 字体（NORMAL.TTF）没有 ●○，兜底用全字体都有的 • 和 –；中文由 tra 给 ●○
	pip_on = "•",
	pip_off = "–",
}

C4MK_UiText = {}
C4MK_UiWrap = 48

-- 渲染路径入口（.menu 每帧求值）：只读缓存
function C4MK_Lbl(key)
	local s = C4MK_UiText[key]
	if s then return s end
	return C4MK_UI_FALLBACK[key] or key
end

-- 带参数取词；只在 Refresh / Buy 这类安全时机调用
local function ui(key, ...)
	local f = C4MK_Lbl(key)
	if select("#", ...) == 0 then return f end
	local ok, s = pcall(string.format, f, ...)
	if ok then return s end
	return f
end

-- 唯一读引擎的取词入口：在 C4MK_Refresh（有角色）里调用一次，把 tra 文本
-- 取进缓存；渲染路径和会话销毁回调都只读 C4MK_UiText。
function C4MK_LoadUiText()
	local tbl = C4MK_TXT
	local out = {}
	if type(tbl) == "table" then
		for i = 1, #UI_TEXT_KEYS do
			local k = UI_TEXT_KEYS[i]
			local ref = tonumber(tbl["ui_" .. k])
			if ref then
				local ok, s = pcall(Infinity_FetchString, ref)
				if ok and type(s) == "string" and s ~= "" then out[k] = s end
			end
		end
		local wref = tonumber(tbl.wrap_ref)
		if wref then
			local ok, s = pcall(Infinity_FetchString, wref)
			if ok and type(s) == "string" then
				local w = tonumber(s)
				if w and w > 0 then C4MK_UiWrap = w end
			end
		end
	end
	C4MK_UiText = out
end

----------------------------------------------------------------------
-- 账本
----------------------------------------------------------------------

function C4MK_Granted(sprite) return loc(sprite, C4MK_GRANTED_VAR) end

-- 已花费 = 各技能线等级之和；高等身法来自 HLA，不消耗点数
function C4MK_Spent(sprite)
	local n = 0
	for i = 1, #C4MK_LINES do
		local line = C4MK_LINES[i]
		if line.kind ~= "hla" then
			n = n + loc(sprite, line.var)
		end
	end
	return n
end

function C4MK_Left(sprite)
	local left = C4MK_Granted(sprite) - C4MK_Spent(sprite)
	if left < 0 then left = 0 end
	return left
end

----------------------------------------------------------------------
-- 加点规则
----------------------------------------------------------------------

-- 第 nextLvl 级要求的"已发放点数"（= 角色等级门槛 / 2）
function C4MK_GateNeed(line, nextLvl)
	if line.kind == "fist" then return 0 end
	if line.kind == "body" then return 3 * nextLvl end
	-- 心法四条各 1 级，门槛看它是第几条：0 / 8 / 16 / 24 级
	if line.kind == "mental" then return 4 * (line.idx - 1) end
	return 0
end

-- 返回不可加点的原因（nil 表示可以加）
function C4MK_BlockReason(id)
	local line = C4MK_Line(id)
	local sp = C4MK_Sprite
	if not line or not sp then return ui("no_target") end
	if line.kind == "hla" then return ui("hla_only") end

	local cur = loc(sp, line.var)
	local nextLvl = cur + 1
	if cur >= line.max then return ui("maxed") end
	if C4MK_Left(sp) < 1 then return ui("no_points") end

	local need = C4MK_GateNeed(line, nextLvl)
	if C4MK_Granted(sp) < need then
		return ui("need_level", need * 2)
	end
	return nil
end

-- 渲染路径入口（.menu 的 clickable lua 每帧求值）：只读缓存。
-- 真正的判定在 C4MK_Refresh 里算好（C4MK_Buy 点击时还会再校验一次，不靠灰显挡人）。
function C4MK_CanBuy(id)
	local v = C4MK_View[id]
	return v ~= nil and v.can == true
end

-- 第 n 级要施放的法术
function C4MK_BuySpell(line, n)
	if line.kind == "fist" then
		local letter = string.sub("abcde", n, n)
		return "c4mkf" .. line.idx .. letter
	elseif line.kind == "body" then
		return "c4mkgb" .. n
	elseif line.kind == "mental" then
		return "c4mkmt" .. line.idx .. "a"
	end
	return nil
end

function C4MK_Buy(id)
	local line = C4MK_Line(id)
	local sp = C4MK_Sprite
	local reason = C4MK_BlockReason(id)
	if reason then
		Infinity_DisplayString("[" .. (line and C4MK_Name(line) or id) .. "] " .. reason)
		return false
	end

	local n = loc(sp, line.var) + 1
	EEex_Sprite_SetLocalInt(sp, line.var, n)
	EEex_Action_ExecuteResponseStringOnAIBaseInstantly(
		'ReallyForceSpellRES("' .. C4MK_BuySpell(line, n) .. '",Myself)', sp)
	-- 身法满级：c4mkgb5 自带 313，等于已打上 HLA 前置标志，这里只记"发过了"
	if line.kind == "body" and n >= line.max then
		EEex_Sprite_SetLocalInt(sp, "c4mkbdxm", 1)
	end
	C4MK_Refresh()
	return true
end

----------------------------------------------------------------------
-- 显示
----------------------------------------------------------------------

-- 圆点之间留一个空格：连写的 ●○○○○ 在英文 13pt 下几乎糊成一条，
-- 分不清已学几级（每级占一格）。字形按语言取（英文 UI 字体没有 ●○）。
function C4MK_Pips(cur, max)
	if max <= 0 then return "" end
	local on, off = C4MK_Lbl("pip_on"), C4MK_Lbl("pip_off")
	local t = {}
	for i = 1, max do
		t[i] = (i <= cur) and on or off
	end
	return table.concat(t, " ")
end

-- ⚠️ 渲染路径不许碰引擎：
-- .menu 里的 `text lua` / `tooltip lua` / `clickable lua` 由引擎**每帧求值**，
-- 而 Infinity_PushMenu 上去的面板在快速读档窗口里还活着——那时 C4MK_Sprite
-- 指向的角色已被引擎释放，再调 EEex_Sprite_GetLocalInt / Infinity_FetchString
-- 就是解引用野指针（bg-eeex-combat-stats 0.90.5 的 0xC0000409 崩溃就是这个）。
-- 所以 C4MK_Text / C4MK_Tip / C4MK_CanBuy 只读 C4MK_View；
-- 真正读引擎的只有 C4MK_Refresh，只在「开页 / 加点 / 会话建立」这些安全时机跑。

-- 行文字（只在 C4MK_Refresh 里调用）
local function LineText(line, cur, name)
	if line.kind == "hla" then
		return name .. "  " .. (cur >= 1 and ui("learned") or ui("unlearned"))
	end

	local pips = C4MK_Pips(cur, line.max)
	local tail
	if line.max == 1 then
		tail = cur >= 1 and ui("learned") or ui("req_level", C4MK_GateNeed(line, 1) * 2)
	else
		tail = cur .. " / " .. line.max
	end
	return name .. "  " .. pips .. "  " .. tail
end

-- 悬停提示：名称/进度 + 下一级要花什么 + tra 里的技能说明（只在 C4MK_Refresh 里调用）
local function LineTip(line, cur, name, sp, blocked)
	local head, body
	if line.kind == "hla" then
		head = name .. "  " .. (cur >= 1 and ui("learned") or ui("unlearned"))
		body = cur >= 1 and ui("hla_by") or ui("hla_hint")
	elseif cur >= line.max then
		head = name .. "  " .. cur .. " / " .. line.max
		body = ui("full")
	else
		local nextLvl = cur + 1
		local need = C4MK_GateNeed(line, nextLvl)
		head = name .. "  " .. cur .. " / " .. line.max
		if C4MK_Granted(sp) < need then
			body = ui("next_locked", nextLvl, need * 2)
		elseif need > 0 then
			body = ui("next_met", nextLvl)
		else
			body = ui("next_plain", nextLvl)
		end
		if blocked then
			body = body .. "\n" .. ui("cannot", blocked)
		end
	end

	local desc = txt("desc_" .. line.id)
	if desc and desc ~= "" then
		-- 引擎不自动折行：按显示宽度手工插换行（英文按词断，中文按字断）
		return head .. "\n" .. body .. "\n\n" .. C4MK_Wrap(desc, C4MK_UiWrap)
	end
	return head .. "\n" .. body
end

-- 渲染路径入口（.menu 每帧求值）：只读缓存，不调任何引擎函数
function C4MK_Text(id)
	local v = C4MK_View[id]
	if v and v.text then return v.text end
	return ""
end

function C4MK_Tip(id)
	local v = C4MK_View[id]
	if v and v.tip then return v.tip end
	return ""
end

-- 唯一读引擎的显示入口。没有角色（文件加载期 / 会话销毁后）时只清缓存，
-- 一个引擎函数都不调 —— 会话销毁回调里也会走这条分支。
function C4MK_Refresh()
	local sp = C4MK_Sprite
	if not sp then
		C4MK_View = {}
		C4MK_Summary = C4MK_Lbl("summary_empty")
		return
	end

	C4MK_LoadUiText()

	local view = {}
	for i = 1, #C4MK_LINES do
		local line = C4MK_LINES[i]
		local cur = loc(sp, line.var)
		local name = C4MK_Name(line)
		local blocked = C4MK_BlockReason(line.id)
		view[line.id] = {
			text = LineText(line, cur, name),
			tip  = LineTip(line, cur, name, sp, blocked),
			can  = (blocked == nil),
		}
	end
	C4MK_View = view
	C4MK_Summary = ui("summary", C4MK_Left(sp), C4MK_Spent(sp), C4MK_Granted(sp))
end

-- 身法满 5 级要打 HLA 前置标志 AP_C4MKBDX0（opcode 313），否则高等身法在 HLA
-- 界面根本不出现。新版由 c4mkgb5 自己带标志，这里只补 v5 之前就满级、身上没标志
-- 的老存档；c4mkbdxm 在这里置位，所以只会补一次。
function C4MK_EnsureBodyHLA(sprite)
	if not sprite then return end
	if loc(sprite, "c4mkbd") < 5 then return end
	if loc(sprite, "c4mkbdxm") >= 1 then return end
	EEex_Sprite_SetLocalInt(sprite, "c4mkbdxm", 1)
	EEex_Action_ExecuteResponseStringOnAIBaseInstantly(
		'ReallyForceSpellRES("c4mkbdx0",Myself)', sprite)
	C4MK_Dbg("grant body HLA marker c4mkbdx0")
end

----------------------------------------------------------------------
-- 页面开关
----------------------------------------------------------------------

-- 页面是否真的在屏上：优先问引擎（Infinity_IsMenuOnStack），
-- 自己的 C4MK_IsOpen 只是回退，避免被引擎关掉后状态脱节
function C4MK_IsPanelOpen()
	if Infinity_IsMenuOnStack then
		local ok, on = pcall(Infinity_IsMenuOnStack, C4MK_MenuName)
		if ok then return on == true or on == 1 end
	end
	return C4MK_IsOpen
end

function C4MK_Open(sprite)
	-- 会话销毁时留下的残栈：这里（UI 已就绪、玩家主动开页）是安全时机，先收掉再开。
	if C4MK_PendingPop then
		C4MK_PendingPop = false
		if C4MK_IsPanelOpen() then pcall(Infinity_PopMenu, C4MK_MenuName) end
		C4MK_IsOpen = false
	end
	C4MK_Sprite = sprite or EEex_Sprite_GetSelected()
	-- 补标志是附带动作，失败也不能挡住开页
	pcall(C4MK_EnsureBodyHLA, C4MK_Sprite)
	C4MK_Refresh()
	C4MK_Dbg("open: sprite=" .. tostring(C4MK_Sprite ~= nil) .. " onStack=" .. tostring(C4MK_IsPanelOpen())
		.. " menuLoaded=" .. tostring(C4MK_MenuLoaded))
	if C4MK_IsPanelOpen() then return end

	local ok, err = pcall(Infinity_PushMenu, C4MK_MenuName)
	C4MK_Dbg("push " .. C4MK_MenuName .. " -> " .. tostring(ok) .. " " .. tostring(err))
	if C4MK_DEBUG then
		-- 探针：元素找不到时 Infinity_SetArea 会抛 Lua 错，可据此判断菜单是否真被引擎注册
		local ok2, err2 = pcall(Infinity_SetArea, "C4MK_Bg", 82, 120, 860, 344)
		C4MK_Dbg("setarea -> " .. tostring(ok2) .. " " .. tostring(err2))
	end
	C4MK_IsOpen = true
end

function C4MK_Close()
	if not C4MK_IsPanelOpen() then
		C4MK_IsOpen = false
		return
	end

	local ok, err = pcall(Infinity_PopMenu, C4MK_MenuName)
	C4MK_Dbg("pop -> " .. tostring(ok) .. " " .. tostring(err))
	C4MK_IsOpen = false
	-- 只记关闭时刻：同一次施法里多出来的 402 不要立刻把页面顶回来。
	-- 不要用"忽略 N 次"的计数 —— 那个计数没人清零，会把之后真实的一次施法也吃掉。
	C4MK_ClosedAt = C4MK_Now()
end

-- 强制收起面板。⚠️ 只能在「会话还活着」时调：HUD 的 onClose 那条路（界面还在）。
-- 会话销毁回调里一律不碰 UI —— 那时界面栈可能已经拆了，
-- Infinity_IsMenuOnStack / Infinity_PopMenu 会落到已释放的对象上（bg-eeex-combat-stats 0.90.6 的崩溃）。
-- 清掉角色指针与渲染缓存：旧指针已失效，面板每帧求值也不能再拿它读引擎。
function C4MK_ForceClose(reason)
	local wasOpen = C4MK_IsPanelOpen()
	if wasOpen and Infinity_PopMenu then
		local ok, err = pcall(Infinity_PopMenu, C4MK_MenuName)
		C4MK_Dbg("force pop (" .. tostring(reason) .. ") -> " .. tostring(ok) .. " " .. tostring(err))
	end
	C4MK_IsOpen = false
	C4MK_Sprite = nil
	C4MK_ClosedAt = nil
	C4MK_View = {}
	C4MK_Summary = ""
	C4MK_PendingPop = false
	return wasOpen
end

-- 把面板绑到父 HUD 的 onClose：HUD 一收（回主菜单、换界面）就跟着收，
-- 比 AddDestroyedListener 更早，不会把残栈留给下一次进游戏。
C4MK_ActionbarOnClose = nil

function C4MK_HookActionbarClose()
	if not EEex_Menu_Find or not EEex_Menu_GetItemFunction or not EEex_Menu_SetItemFunction then
		return false
	end
	local menu = EEex_Menu_Find("WORLD_ACTIONBAR")
	if not menu or not menu.reference_onClose then return false end

	local current = EEex_Menu_GetItemFunction(menu.reference_onClose)
	-- 同一次 UI 载入里重复调用不要重复包
	if C4MK_ActionbarOnClose and current == C4MK_ActionbarOnClose then return true end

	local old = type(current) == "function" and current or function() end
	C4MK_ActionbarOnClose = function()
		pcall(C4MK_ForceClose, "actionbar close")
		return old()
	end
	EEex_Menu_SetItemFunction(menu.reference_onClose, C4MK_ActionbarOnClose)
	return true
end

function C4MK_Toggle(sprite)
	if C4MK_IsPanelOpen() then
		C4MK_Close()
	else
		C4MK_Open(sprite)
	end
end

-- opcode 402 回调（函数名必须 ≤8 字符且全大写）
-- 由先天能力「技能学习」c4mkski1.spl 触发 → 打开技能点面板
function C4MKUI(op402, sprite)
	C4MK_Dbg("402 fired: sprite=" .. tostring(sprite ~= nil))
	-- 只开不关；已经在屏上就直接返回（同一次施法可能 decode 两遍）
	if C4MK_IsPanelOpen() then return end
	local t = C4MK_Now()
	if C4MK_ClosedAt and t > 0 and (t - C4MK_ClosedAt) < 2 then
		C4MK_Dbg("402 ignored (just closed)")
		return
	end
	C4MK_Open(sprite)
end

-- 按键监听：① 读档后第一次按键把可能残留的旧面板收掉（会话销毁回调里不能做的 UI
-- 调用挪到这里）；② 调试热键（默认关，见文件顶部 C4MK_DEBUG_KEY）。
--   正式入口是先天能力「技能学习」（opcode 402）；这个 K 只是排查时的后门。
-- 注意：EEex_Key_GetFromName 底层是 SDL 引擎调用，不能在 M_*.lua 顶层跑（加载期会崩），
-- 所以调试键在第一次按键时才解析。
C4MK_DebugKey = nil
if EEex_Key_AddPressedListener then
	EEex_Key_AddPressedListener(function(key)
		if C4MK_PendingPop then
			C4MK_PendingPop = false
			-- 先问引擎在不在栈上：面板一般随世界界面一起销毁，没事就别盲弹
			pcall(function()
				if Infinity_IsMenuOnStack and Infinity_PopMenu then
					local on = Infinity_IsMenuOnStack(C4MK_MenuName)
					if on == true or on == 1 then Infinity_PopMenu(C4MK_MenuName) end
				end
			end)
			C4MK_IsOpen = false
			C4MK_Dbg("pending pop cleared")
		end
		if C4MK_DEBUG_KEY then
			if not C4MK_DebugKey and EEex_Key_GetFromName then
				C4MK_DebugKey = EEex_Key_GetFromName("k")
			end
			if C4MK_DebugKey and key == C4MK_DebugKey then
				C4MK_Dbg("key K pressed")
				C4MK_Toggle()
			end
		end
	end)
end

-- .menu 放进 override 不会被引擎自动加载：必须调 EEex_Menu_LoadFile 交给引擎，
-- 且时机要在 UI 主文件加载完成之后（EEex_Menu_AddAfterMainFileLoadedListener）。
C4MK_MenuLoaded = false
if EEex_Menu_LoadFile and EEex_Menu_AddAfterMainFileLoadedListener then
	EEex_Menu_AddAfterMainFileLoadedListener(function()
		if C4MK_MenuLoaded then return end
		local ok, err = pcall(EEex_Menu_LoadFile, "c4mksp")
		C4MK_MenuLoaded = ok
		if C4MK_DEBUG then
			pcall(print, "[C4MK] load c4mksp -> " .. tostring(ok) .. " " .. tostring(err))
		end
		-- HUD 收起时同步收面板（比 AddDestroyedListener 更早）
		pcall(C4MK_HookActionbarClose)
	end)
end

-- 会话销毁（回主菜单 / 读档 / 退游戏）：**只清内存，不碰 UI/引擎**。
-- 回调时机是「引擎已经清理完会话」，界面栈可能已经拆掉 ——
-- 这里调 Infinity_IsMenuOnStack / Infinity_PopMenu 会落到已释放对象上
-- （bg-eeex-combat-stats 0.90.6：面板开着快速读档必崩 0xC0000409 就是这一步）。
-- 残留面板留到下一次安全时机收：读档后第一次按键（上面的按键监听），或开页时（C4MK_Open）。
if EEex_GameState_AddDestroyedListener then
	EEex_GameState_AddDestroyedListener(function()
		C4MK_PendingPop = true
		C4MK_IsOpen = false
		C4MK_Sprite = nil
		C4MK_ClosedAt = nil
		C4MK_View = {}
		C4MK_Summary = ""
	end)
end

-- 新会话初始化：上一次异常退出可能把面板留在栈上，这里再兜一次
if EEex_GameState_AddInitializedListener then
	EEex_GameState_AddInitializedListener(function()
		pcall(function()
			if Infinity_IsMenuOnStack and Infinity_PopMenu then
				local on = Infinity_IsMenuOnStack(C4MK_MenuName)
				if on == true or on == 1 then Infinity_PopMenu(C4MK_MenuName) end
			end
		end)
		C4MK_PendingPop = false
		C4MK_IsOpen = false
		C4MK_Sprite = nil
		C4MK_View = {}
		C4MK_Summary = ""
	end)
end

-- 先填一遍默认值，避免菜单在首次刷新前渲染空表报错
-- 注意：这里不能调用 Infinity_DisplayString —— 本文件由 includes.lua 在 UI 初始化阶段加载，
-- 此时该函数会触发原生访问违例（0xC0000005），pcall 也挡不住。
C4MK_Refresh()