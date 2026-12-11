#!/usr/bin/env python3
"""Validate the Hunyuan Monk translation catalog and panel UI wiring.

Usage:
    python tools/check_i18n.py [--strict]

Checks:
  * game.tra / setup.tra id sets match across languages (schinese is the base)
  * ui_keys.tsv <-> both game.tra files <-> sp_ui.tph <-> M_C4MKT.lua
  * M_C4MK.lua UI_TEXT_KEYS / C4MK_UI_FALLBACK match the catalog, and every
    ui("key") / C4MK_Lbl("key") reference exists
  * %s / %d placeholder count and order against the args column
  * english text contains no CJK ideographs
  * c4mksp.menu has no hard-coded CJK text outside comments
  * per-slot width budget (CJK 1.0em / Latin 0.7em, maxpx from the tsv)
  * @3005 (panel tooltip wrap width) is a sane integer for each language
  * every lang/<dir>/ is complete and declared by a LANGUAGE block in the tp2

--strict turns width overflow into a failure as well.
"""
import argparse
import io
import os
import re
import sys

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MOD = os.path.join(BASE, "c4Monk")
LANG_DIR = os.path.join(MOD, "lang")
BASE_LANG = "schinese"

TRA_RE = re.compile(r"@(-?\d+)\s*=\s*~(.*?)~", re.S)
PH_RE = re.compile(r"%(s|d|%)")
CJK_RE = re.compile(r"[\u3400-\u4dbf\u4e00-\u9fff]")
WIDE_RE = re.compile(r"[\u3400-\u4dbf\u4e00-\u9fff\uac00-\ud7af\u1100-\u11ff]")

# @3005 是折行宽度（不是界面文案），不进 ui_keys.tsv
WRAP_ID = 3005


def fail(msg):
    print("ERROR: " + msg, file=sys.stderr)
    raise SystemExit(1)


def read_text(path):
    with io.open(path, encoding="utf-8-sig") as fh:
        return fh.read()


def strip_comments(text, prefix="//"):
    keep = []
    for line in text.splitlines():
        if line.lstrip().startswith(prefix):
            continue
        keep.append(line)
    return "\n".join(keep)


def read_tra(path):
    body = strip_comments(read_text(path))
    out = {}
    for m in TRA_RE.finditer(body):
        rid = int(m.group(1))
        if rid in out:
            fail("%s: duplicate id @%d" % (path, rid))
        out[rid] = m.group(2)
    return out


def read_tsv():
    path = os.path.join(MOD, "lang", "ui_keys.tsv")
    rows, seen = [], set()
    for lineno, line in enumerate(read_text(path).splitlines(), 1):
        line = line.rstrip("\r\n")
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        parts = line.split("\t")
        if len(parts) < 5:
            fail("%s:%d: expected 5 tab-separated columns" % (path, lineno))
        try:
            rid, maxpx, pt = int(parts[0]), int(parts[3]), int(parts[4])
        except ValueError:
            fail("%s:%d: id/maxpx/pt must be integers" % (path, lineno))
        key = parts[1].strip()
        if rid in seen:
            fail("%s:%d: duplicate id %d" % (path, lineno, rid))
        seen.add(rid)
        rows.append({"id": rid, "key": key, "args": parts[2].strip(),
                     "maxpx": maxpx, "pt": pt})
    rows.sort(key=lambda r: r["id"])
    return rows


def parse_args(spec):
    if spec in ("-", ""):
        return []
    out = []
    for part in spec.split(","):
        part = part.strip()
        if not part:
            continue
        if ":" not in part:
            fail("bad args entry %r in ui_keys.tsv" % part)
        out.append(part.split(":", 1)[1].strip())
    return out


def char_em(ch):
    return 1.0 if ord(ch) >= 0x2E80 else 0.7


def find_langs():
    """Every lang/<dir>/ on disk is checked, so a new language cannot skip tests."""
    dirs = sorted(d for d in os.listdir(LANG_DIR)
                  if os.path.isdir(os.path.join(LANG_DIR, d)))
    if BASE_LANG not in dirs:
        fail("lang/%s: base language directory is missing" % BASE_LANG)
    return [BASE_LANG] + [d for d in dirs if d != BASE_LANG]


def check_lang_dirs(langs, errors, warnings):
    tp2 = read_text(os.path.join(MOD, "c4Monk.tp2"))
    declared = set(m.lower() for m in re.findall(
        r"c4monk/lang/([A-Za-z0-9_]+)/setup\.tra", tp2, re.I))
    for lang in langs:
        d = os.path.join(LANG_DIR, lang)
        for name in ("game.tra", "setup.tra"):
            if not os.path.isfile(os.path.join(d, name)):
                errors.append("lang/%s: missing %s" % (lang, name))
        readme = os.path.join(d, "readme.pdf")
        if not os.path.isfile(readme):
            warnings.append("lang/%s: no readme.pdf, the installer falls back to "
                            "lang/%s/readme.pdf" % (lang, BASE_LANG))
    for lang in sorted(set(langs) - declared):
        errors.append("lang/%s: no LANGUAGE block in c4Monk.tp2, players cannot pick it"
                      % lang)
    for lang in sorted(declared - set(langs)):
        errors.append("c4Monk.tp2: LANGUAGE block points at missing lang/%s/" % lang)


def width_px(text, pt):
    return sum(char_em(c) for c in text) * pt


def main():
    global LANGS
    ap = argparse.ArgumentParser()
    ap.add_argument("--strict", action="store_true",
                    help="treat width overflow as an error")
    opts = ap.parse_args()

    LANGS = find_langs()
    rows = read_tsv()
    ui_ids = set(r["id"] for r in rows)
    ui_keys = set(r["key"] for r in rows)
    errors, warnings = [], []

    check_lang_dirs(LANGS, errors, warnings)

    # 1) per-language tra
    texts = {}
    for lang in LANGS:
        texts[lang] = read_tra(os.path.join(MOD, "lang", lang, "game.tra"))
    base_setup = set(read_tra(os.path.join(MOD, "lang", BASE_LANG, "setup.tra")))
    for lang in LANGS:
        if set(read_tra(os.path.join(MOD, "lang", lang, "setup.tra"))) != base_setup:
            errors.append("%s: setup.tra id set differs from %s" % (lang, BASE_LANG))

    base_ids = set(texts[BASE_LANG])
    for lang in LANGS:
        got = set(texts[lang])
        if got != base_ids:
            errors.append("%s game.tra: missing ids %s / extra ids %s" % (
                lang, sorted(base_ids - got), sorted(got - base_ids)))
        for rid in sorted(got):
            if rid >= 3000 and rid != WRAP_ID and rid not in ui_ids:
                errors.append("%s game.tra: id @%d is in the UI range but not in ui_keys.tsv"
                              % (lang, rid))

    # 1b) @3005：折行宽度，必须是整数且与字形宽度匹配
    wrap_note = []
    for lang in LANGS:
        raw = texts[lang].get(WRAP_ID)
        if raw is None:
            continue  # id parity already reported it
        if not re.match(r"^\d+$", raw.strip()):
            errors.append("%s game.tra: @%d must be a plain integer, got %r"
                          % (lang, WRAP_ID, raw))
            continue
        units = int(raw.strip())
        wrap_note.append("%s %d" % (lang, units))
        if not 8 <= units <= 200:
            errors.append("%s game.tra: @%d = %d is outside the sane range 8..200"
                          % (lang, WRAP_ID, units))
        wide = any(WIDE_RE.search(texts[lang].get(r["id"], "")) for r in rows)
        if wide and units > 32:
            errors.append("%s game.tra: @%d = %d is too wide for a CJK/Hangul UI "
                          "(expect <= 32)" % (lang, WRAP_ID, units))
        if not wide and units < 40:
            errors.append("%s game.tra: @%d = %d is too narrow for a narrow-glyph "
                          "language such as English (expect >= 40)" % (lang, WRAP_ID, units))

    # 2) placeholders + width + english must not contain CJK
    worst = (0.0, "", "")
    for r in rows:
        want = parse_args(r["args"])
        for lang in LANGS:
            text = texts[lang].get(r["id"])
            if text is None:
                errors.append("%s game.tra: missing UI id @%d (%s)" % (lang, r["id"], r["key"]))
                continue
            got = [m.group(1) for m in PH_RE.finditer(text) if m.group(1) != "%"]
            if len(got) != len(want):
                errors.append("%s @%d %s: %d placeholders, args want %d (%s)" % (
                    lang, r["id"], r["key"], len(got), len(want), r["args"]))
                continue
            for i, (typ, ph) in enumerate(zip(want, got)):
                expect = "d" if typ == "int" else "s"
                if ph != expect:
                    errors.append("%s @%d %s: placeholder #%d is %%%s, arg %s wants %%%s" % (
                        lang, r["id"], r["key"], i + 1, ph, typ, expect))
            w = width_px(text, r["pt"])
            if r["maxpx"] > 0 and w / r["maxpx"] > worst[0]:
                worst = (w / r["maxpx"], lang, r["key"])

    for lang in LANGS:
        if lang == BASE_LANG:
            continue
        for rid, text in sorted(texts[lang].items()):
            if CJK_RE.search(text):
                errors.append("%s game.tra: id @%d still contains CJK text" % (lang, rid))

    # 3) sp_ui.tph resolves every UI id
    tph = read_text(os.path.join(MOD, "lib", "sp_ui.tph"))
    resolved = set(int(x) for x in re.findall(r"RESOLVE_STR_REF\s*\(@(\d+)\)", tph))
    for rid in sorted(ui_ids - resolved):
        errors.append("lib/sp_ui.tph: UI id @%d is never resolved to a strref" % rid)

    # 4) M_C4MKT.lua exposes every ui_<key>
    mkt = read_text(os.path.join(MOD, "lua", "M_C4MKT.lua"))
    mkt_keys = set(re.findall(r'ui_([a-z_]+)\s*=\s*"%ui_\1%"', mkt))
    if mkt_keys != ui_keys:
        errors.append("lua/M_C4MKT.lua ui_* keys: missing %s / extra %s" % (
            sorted(ui_keys - mkt_keys), sorted(mkt_keys - ui_keys)))
    if 'wrap_ref = "%ui_wrap_ref%"' not in mkt:
        errors.append("lua/M_C4MKT.lua: missing wrap_ref = \"%ui_wrap_ref%\"")

    # 5) M_C4MK.lua tables and references
    mk = read_text(os.path.join(MOD, "lua", "M_C4MK.lua"))
    m = re.search(r"local UI_TEXT_KEYS = \{(.*?)\}", mk, re.S)
    if not m:
        fail("lua/M_C4MK.lua: cannot find UI_TEXT_KEYS")
    listed = set(re.findall(r'"([a-z_]+)"', m.group(1)))
    if listed != ui_keys:
        errors.append("M_C4MK.lua UI_TEXT_KEYS: missing %s / extra %s" % (
            sorted(ui_keys - listed), sorted(listed - ui_keys)))

    m = re.search(r"C4MK_UI_FALLBACK = \{(.*?)\n\}", mk, re.S)
    if not m:
        fail("lua/M_C4MK.lua: cannot find C4MK_UI_FALLBACK")
    fallback = set(re.findall(r"([a-z_]+) = ", m.group(1)))
    if fallback != ui_keys:
        errors.append("M_C4MK.lua C4MK_UI_FALLBACK: missing %s / extra %s" % (
            sorted(ui_keys - fallback), sorted(fallback - ui_keys)))

    refs = set(re.findall(r'ui\("([a-z_]+)"', mk))
    refs.update(re.findall(r"C4MK_Lbl\('([a-z_]+)'\)", mk))
    for key in sorted(refs - ui_keys):
        errors.append("M_C4MK.lua references unknown UI key %r" % key)

    # 6) menu must not hard-code CJK
    menu = strip_comments(read_text(os.path.join(MOD, "menu", "c4mksp.menu")), "--")
    for line in menu.splitlines():
        if CJK_RE.search(line):
            errors.append("menu/c4mksp.menu: hard-coded CJK text: %r" % line.strip())
            break

    # 7) width budget
    if worst[0] > 1.0:
        msg = "width overflow: %s %s at %.0f%% of maxpx" % (
            worst[1], worst[2], worst[0] * 100)
        (errors if opts.strict else warnings).append(msg)

    for w in warnings:
        print("WARN: " + w)
    if errors:
        for e in errors:
            print("ERROR: " + e, file=sys.stderr)
        raise SystemExit(1)

    print("i18n OK (%d game ids x %d languages, %d UI keys, worst width %.0f%% = %s %s, wrap %s)" % (
        len(base_ids), len(LANGS), len(rows), worst[0] * 100, worst[1], worst[2],
        " / ".join(wrap_note)))


if __name__ == "__main__":
    main()