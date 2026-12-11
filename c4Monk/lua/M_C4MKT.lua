-- 由 WeiDU 在安装时生成（strref 取自当前语言的 tra）。
-- 仓库里的这一份是模板：安装时 `COPY ... EVAL` 会把下面的占位符换成数字。
-- 如果替换没生效，值会留着占位符原文，M_C4MK.lua 会退回内置名称。

C4MK_TXT = {
	name_body  = "%n_body%",
	name_bodyx = "%n_bodyx%",

	name_m1 = "%n_m1%",
	name_m2 = "%n_m2%",
	name_m3 = "%n_m3%",
	name_m4 = "%n_m4%",

	name_f1 = "%n_f1%",
	name_f2 = "%n_f2%",
	name_f3 = "%n_f3%",
	name_f4 = "%n_f4%",
	name_f5 = "%n_f5%",
	name_f6 = "%n_f6%",
	name_f7 = "%n_f7%",

	desc_body   = "%d_body%",
	desc_bodyx  = "%d_bodyx%",

	desc_m1 = "%d_m1%",
	desc_m2 = "%d_m2%",
	desc_m3 = "%d_m3%",
	desc_m4 = "%d_m4%",

	desc_f1 = "%d_f1%",
	desc_f2 = "%d_f2%",
	desc_f3 = "%d_f3%",
	desc_f4 = "%d_f4%",
	desc_f5 = "%d_f5%",
	desc_f6 = "%d_f6%",
	desc_f7 = "%d_f7%",

	-- 面板 UI（v5.1）。键名与 lang/ui_keys.tsv、M_C4MK.lua 的 UI_TEXT_KEYS 一一对应
	ui_title = "%ui_title%",
	ui_close = "%ui_close%",
	ui_sec_body = "%ui_sec_body%",
	ui_sec_mind = "%ui_sec_mind%",
	ui_sec_fist = "%ui_sec_fist%",
	ui_summary = "%ui_summary%",
	ui_summary_empty = "%ui_summary_empty%",
	ui_learned = "%ui_learned%",
	ui_unlearned = "%ui_unlearned%",
	ui_req_level = "%ui_req_level%",
	ui_full = "%ui_full%",
	ui_next_plain = "%ui_next_plain%",
	ui_next_locked = "%ui_next_locked%",
	ui_next_met = "%ui_next_met%",
	ui_cannot = "%ui_cannot%",
	ui_hla_by = "%ui_hla_by%",
	ui_hla_hint = "%ui_hla_hint%",
	ui_no_target = "%ui_no_target%",
	ui_hla_only = "%ui_hla_only%",
	ui_maxed = "%ui_maxed%",
	ui_no_points = "%ui_no_points%",
	ui_need_level = "%ui_need_level%",
	ui_pip_on = "%ui_pip_on%",
	ui_pip_off = "%ui_pip_off%",

	-- 提示文本折行宽度（显示单位：ASCII=1，CJK=2）的 strref；文本是 game.tra 的 @3005
	wrap_ref = "%ui_wrap_ref%",
}