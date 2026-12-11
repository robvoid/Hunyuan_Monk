# 给混元武僧加一门语言

只需要文本编辑器，不需要改 Lua 或 WeiDU 脚本。全部改动集中在 `c4Monk/lang/<语言>/` 与
`c4Monk/c4Monk.tp2` 的几行登记，剩下的由安装期自动完成。

## 1. 复制目录

```
c4Monk/lang/english/   →   c4Monk/lang/<语言>/
```

目录名用 WeiDU 惯例的英文名（`russian` / `polish` / `german` / `french` / `spanish` /
`italian` / `korean` / `japanese` …）。这个目录名同时是 `LANGUAGE` 块的第二个参数，
也是玩家在安装器里选中后 `AUTO_TRA` 去加载 `game.tra` 的地方。

## 2. 翻 `game.tra`（161 条）

| id 段 | 内容 | 注意 |
|---|---|---|
| `@200` – `@2026` | 职业 / 技能名与说明 | **不是面板专用**：法术、物品的描述 `SAY` 引用的就是同一条，翻错会在法术书与物品栏里看到 |
| `@3000` – `@3026` | 技能点面板的 22 条界面文案 | 宽度预算见 `lang/ui_keys.tsv`（`maxpx` 列） |
| `@3005` | 面板提示折行宽度 | **不是文案**，见下面第 5 节 |

硬性要求：

- `%d` / `%s` 的**数量和顺序**不能动（校验器逐个比对 `ui_keys.tsv` 的 args）。
- 文件保持 **UTF-8 + CRLF**；`//` 开头的注释行可以保留，也可以按语言改。
- 英文版不允许残留中日韩字符，其它语言没有这个限制。

## 3. 翻 `setup.tra`（6 条）

`@-1` / `@-101` / `@-102`：组件名与组件说明；
`@-103`：安装成功的提示（`PRINT`）；
`@-10000` / `@-10001`：游戏版本与 EEex 前置条件的报错文案。

## 4. 在 `c4Monk.tp2` 里登记

在现有两个 `LANGUAGE` 块后面照抄一段：

```
LANGUAGE
  ~Русский~ ~russian~
              ~c4monk/lang/russian/setup.tra~
```

- 第一个参数是安装器里显示的名字（可以用母语写），第二个是目录名。
- **`game.tra` 不要写进 `LANGUAGE` 块**：它由 tp2 顶部的 `AUTO_TRA ~%tra_loc%/lang/%s~`
  按语言目录自动加载（`lib/_always.tph` 里 `LAF run ... tra=game`）。
- 写在 `LANGUAGE` 块里的 tra 只用于安装界面文案，`game.tra` 里的 `@200+` 在组件里
  `SAY` / `RESOLVE_STR_REF` 时才会被解析。

## 5. 折行宽度 `@3005`

面板里的说明文本由 `M_C4MK.lua` 的 `C4MK_Wrap` 手工断行，单位是**显示宽度**
（ASCII 计 1，CJK 计 2）：

| 语言类型 | 取值 |
|---|---|
| 中日韩（汉字 / 假名 / 谚文） | `~24~` |
| 拉丁、西里尔等窄字形 | `~48~` |

`lib/sp_ui.tph` 把 `@3005` 解析成 strref，`M_C4MK.lua` 取回数字，所以**加语言不用改代码**。
取值明显不合理会被校验器拦下：CJK 语言 > 32、非 CJK 语言 < 40 都报错。

## 6. 译文宽度

`ui_keys.tsv` 的 `maxpx` 是槽位像素预算（保守模型：CJK 1.0em、拉丁 0.7em/字符）。
超预算时优先换缩写或删冗词，不要靠缩字号硬塞。换算示例：标题 360px / 18pt，
英文最坏情况已到 94%。

## 7. 跑校验（必做）

```powershell
python tools/check_i18n.py
python tools/check_i18n.py --strict    # 把宽度超预算也算失败
```

它检查：

- 所有语言 `game.tra` / `setup.tra` 的 id 集合与 `schinese` 完全一致（新增语言会被自动纳入）；
- `ui_keys.tsv` ↔ tra ↔ `sp_ui.tph` ↔ `M_C4MKT.lua` ↔ `M_C4MK.lua` 的 UI key 链路；
- 占位符数量与类型；
- `@3005` 是整数且在合理范围、与字形宽度匹配；
- `lang/<语言>/` 里 `game.tra` + `setup.tra` 齐全，且 tp2 里有对应 `LANGUAGE` 块。

预期基线（两门语言时）：

```
i18n OK (161 game ids x 2 languages, 22 UI keys, worst width 94% = english title, wrap schinese 24 / english 48)
```

改了 Lua 逻辑的话再跑两个运行时的桩测（纯翻译不需要）：

```powershell
C:\tools\lua-5.2.4_Win64_bin\lua52.exe scripts\test_c4mk_lua.lua
cd scripts\luajit-host; dotnet run --no-build -- ..\..\scripts\test_c4mk_lua.lua
```

## 8. 可选：`readme.pdf`

不放也能安装，但安装器会回落到 `lang/schinese/readme.pdf`（校验器会给一条 `WARN`）。
要放就按 `README.md` 的内容导出同名 PDF 到 `lang/<语言>/readme.pdf`——**别只改版本号**，
正文必须与当前版本一致。

## 不要做的事

- **不要新建 `M_C4MK<xx>.lua` 之类的语言文件**。面板文本在安装期就解析成 tlk strref 写进
  `M_C4MKT.lua` 了；多语言不需要、也不能靠运行期切 Lua 表（原因见
  `docs/eeex-ui-notes.md` §10：技能名与法术描述共用同一条 tra，必须跟安装语言一致）。
- 不要在 `.menu` 或 `M_C4MK.lua` 里写译文——那里只有英文兜底串，改动会破坏「tra 是唯一翻译源」。
- 不要把 `@3005` 当成界面文案去翻译。