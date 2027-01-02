#!/usr/bin/env python3
"""The phrases of the game and what each language lacks (decisions 183, 186, src/shared/content/lang.gd).

Every text a player reads is a key in square brackets, `"[bag_is_full]"`: each such
string literal in src/ (but logs: print, push_error...), a pattern of keys there (`"[play_do_%s]"`: every English key
that fits it) and each quoted key in content/ (`title` and `description`, YAML_FIELD, must be keys). The code's go to content/core/lang/<code>.yaml, a mod's manifest's to
content/<mod>/lang/, a bundle's data and manifest's to <bundle>/lang/. A key there is
`[<mod>.<kind>.<id>]` (`[tools.items.stone_axe]`, its description `….about`), a mod's
`[<mod>.mod]`, a bundle's `[<mod>.<bundle>.bundle]`.

    python3 tools/lang_check.py                 what every language lacks, exit 1 on a broken file,
                                                a key glued to values (glued), Russian text in the code
                                                or a title / description that is no key
    python3 tools/lang_check.py --write ru      adds the keys ru lacks, empty, to its files, and drops
                                                those no longer used
    python3 tools/lang_check.py --missing ru    the keys ru lacks, as JSON {key: file}
    python3 tools/lang_check.py --strict en,ru  exit 1 when one of these lacks a key too

A translation must keep the English's `%s`, `%d`... in the same order.
"""
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CONTENT = os.path.join(ROOT, "content")
LANGS = ["en", "fr", "it", "de", "es", "pl", "pt", "ru", "tr", "uk"]
SOURCE = "en"
RUSSIAN = re.compile(r"[А-Яа-яЁё]")
KEY = re.compile(r"^\[[a-z0-9_.]+\]$")
LITERAL = re.compile(r'"((?:[^"\\\n]|\\.)*)"')
FORMAT = re.compile(r"%[-+ 0#]*\d*(?:\.\d+)?[sdifxXc%]")
# The languages' own names (Lang.LANGS), the Russian letters typed for a code's (CharacterCode.ALIKE), and the names no
# player may take (Server.RESERVED_NAMES): the Russian text the code may hold.
OWN_NAMES = {"src/shared/content/lang.gd", "src/shared/net/character_code.gd"}
RESERVED = {"сервер", "админ", "система"}
LOG_CALLS = ("print(", "printerr(", "push_error(", "push_warning(", "assert(", "print_debug(")
# Files where a phrase may be glued to values with `%` or `+` (see glued): the server's
# replies to commands (its console, an op's chat, «/test» from a host or on a playtest server), the draw census of the stats panel,
# and a new team's name, which the players then edit as plain text.
GLUE_OK = {"src/server/server.gd", "src/server/requests.gd", "src/server/playtest_host.gd", "src/server/test_commands.gd",
           "src/client/view/shaders/draw_census.gd",
           "src/shared/game/people/teams.gd"}


def unescape(s):
    out = []
    i = 0
    while i < len(s):
        c = s[i]
        if c == "\\" and i + 1 < len(s):
            n = s[i + 1]
            if n == "n":
                out.append("\n")
            elif n == "t":
                out.append("\t")
            elif n == "u" and i + 5 < len(s) + 1:
                out.append(chr(int(s[i + 2:i + 6], 16)))
                i += 6
                continue
            else:
                out.append(n)
            i += 2
            continue
        out.append(c)
        i += 1
    return "".join(out)


def code_part(line):
    """The line without its comment."""
    quote = None
    i = 0
    while i < len(line):
        c = line[i]
        if quote:
            if c == "\\":
                i += 2
                continue
            if c == quote:
                quote = None
        elif c in "\"'":
            quote = c
        elif c == "#":
            return line[:i]
        i += 1
    return line


RUN = re.compile(r'"((?:[^"\\\n]|\\.)*)"((?:\s*\+\s*"(?:[^"\\\n]|\\.)*")*)')


def code_texts():
    """(relative path, the code with comments, logs and doc lines blanked) of src/."""
    for base, _dirs, files in os.walk(os.path.join(ROOT, "src")):
        for f in sorted(files):
            if not f.endswith(".gd"):
                continue
            path = os.path.join(base, f)
            rel = os.path.relpath(path, ROOT)
            with open(path, encoding="utf-8") as fh:
                raw_lines = fh.read().split("\n")
            kept = []
            for raw in raw_lines:
                line = code_part(raw)
                st = line.strip()
                kept.append("" if st.startswith(LOG_CALLS) or st.startswith("##") else line)
            yield rel, "\n".join(kept)


def code_phrases():
    """{phrase: first file:line} of src/; literals joined by `+` are one phrase."""
    out = {}
    for rel, text in code_texts():
            for m in RUN.finditer(text):
                parts = [m.group(1)] + re.findall(r'"((?:[^"\\\n]|\\.)*)"', m.group(2) or "")
                s = "".join(unescape(x) for x in parts)
                if KEY.match(s):
                    out.setdefault(s, "%s:%d" % (rel, text.count("\n", 0, m.start()) + 1))
    return out


PATTERN = re.compile(r"^\[(?=[^%\]]*[a-z]{3})[a-z0-9_.]*%[sd][a-z0-9_.]*\]$")


def pattern_phrases():
    """{phrase: first file:line} of the English keys the code makes by a pattern (`"[play_do_%s]" % deed`)."""
    out = {}
    keys = read_lang(lang_path("core", SOURCE))
    for rel, text in code_texts():
        for m in LITERAL.finditer(text):
            if not PATTERN.match(m.group(1)):
                continue
            fits = re.compile("^" + re.sub("%[sd]", "[a-z0-9_]+", re.escape(m.group(1))) + "$")
            where = "%s:%d" % (rel, text.count("\n", 0, m.start()) + 1)
            for k in keys:
                if fits.match(k):
                    out.setdefault(k, where)
    return out


def russian_in_code():
    """["file:line: text"] of Russian text in the code: a player's text is a key."""
    out = []
    for rel, text in code_texts():
        if rel in OWN_NAMES:
            continue
        for m in RUN.finditer(text):
            if RUSSIAN.search(m.group(0)) and m.group(1) not in RESERVED:
                n = text.count("\n", 0, m.start()) + 1
                out.append("%s:%d: %s" % (rel, n, text.split("\n")[n - 1].strip()))
    return out


TOOL_FIELD = re.compile(r"(?:^|[{,\s])tool:\s*([a-z_]+)")
GROUPS_FIELD = re.compile(r"^\s+groups:\s*\[([^\]]*)\]")
BREEDS_FIELD = re.compile(r"^\s+breeds:\s*\[([^\]]*)\]")
# What is no text: the `line` of a kite is its length.
NUMBER = re.compile(r"^[\d.]+$")
YAML_FIELD = re.compile(r"^\s*(?:-\s+)?(title|description|line|hint|advice):\s*(.+?)\s*$")


def yaml_scalar(v):
    v = v.strip()
    if v.startswith('"') and v.endswith('"') and len(v) >= 2:
        return unescape(v[1:-1])
    if v.startswith("'") and v.endswith("'") and len(v) >= 2:
        return v[1:-1].replace("''", "'")
    # A plain scalar: cut a comment.
    m = re.search(r"\s#", v)
    return v[:m.start()].strip() if m else v


def glued():
    """["file:line: text"] of phrases put together with values by `%` or `+` instead of
    Lang.line / Lang.f: the table has the template, not the text made of it, so it
    shows as the key on the screen."""
    out = []
    for rel, text in code_texts():
        if rel in GLUE_OK:
            continue
        for m in RUN.finditer(text):
            parts = [m.group(1)] + re.findall(r'"((?:[^"\\\n]|\\.)*)"', m.group(2) or "")
            if not KEY.match("".join(parts)):
                continue
            after = text[m.end():].lstrip(" \t")
            before = text[:m.start()].rstrip(" \t\n\\")
            if after.startswith("%") or after.startswith("+") or before.endswith("+"):
                n = text.count("\n", 0, m.start()) + 1
                out.append("%s:%d: %s" % (rel, n, text.split("\n")[n - 1].strip()))
    return out


NOT_KEYS = []


def content_phrases():
    """{lang dir (relative to content/): {phrase: file}} of the content's titles and descriptions;
    the ones that are no key go to NOT_KEYS."""
    out = {}
    del NOT_KEYS[:]
    for base, dirs, files in os.walk(CONTENT):
        dirs.sort()
        rel_base = os.path.relpath(base, CONTENT)
        if rel_base.split(os.sep)[0].startswith("_"):
            continue
        for f in sorted(files):
            if not f.endswith(".yaml") or rel_base.endswith("lang"):
                continue
            path = os.path.join(base, f)
            if f == "mod.yaml" or f == "bundle.yaml":
                owner = rel_base
            elif os.path.basename(base) == "data":
                owner = os.path.dirname(rel_base)
            elif rel_base == "core" or rel_base == os.path.join("core", "sprites") and f == "player.yaml":
                # The signs of the test and the demo world; the names of the looks to pick (Looks): every quoted key.
                with open(path, encoding="utf-8") as fh:
                    for n, raw in enumerate(fh, 1):
                        for lit in LITERAL.findall(raw):
                            if KEY.match(lit):
                                out.setdefault("core", {}).setdefault(lit, "%s:%d" % (os.path.relpath(path, ROOT), n))
                continue
            else:
                continue
            with open(path, encoding="utf-8") as fh:
                for n, raw in enumerate(fh, 1):
                    # A tool class is named by the key [tool.<class>] (Items.tool_title), core's or the mod's own.
                    t = TOOL_FIELD.search(raw) if f == "items.yaml" else None
                    if t and t.group(1) != "none":
                        key = "[tool.%s]" % t.group(1)
                        if not any(key in o for o in out.values()):
                            out.setdefault("core", {})[key] = "%s:%d" % (os.path.relpath(path, ROOT), n)
                    # A group of items is named by the key [group.<word>] (Items.group_title), core's or the mod's own.
                    g = GROUPS_FIELD.search(raw) if f == "items.yaml" else None
                    for word in (g.group(1).split(",") if g else []):
                        key = "[group.%s]" % word.strip()
                        if word.strip() and not any(key in o for o in out.values()):
                            out.setdefault("core", {})[key] = "%s:%d" % (os.path.relpath(path, ROOT), n)
                    # An animal's breed is named by the key [breed.<word>] (AiRules.breed_title), core's or the mod's own.
                    b = BREEDS_FIELD.search(raw) if f == "creatures.yaml" else None
                    for word in (b.group(1).split(",") if b else []):
                        key = "[breed.%s]" % word.strip()
                        if word.strip() and not any(key in o for o in out.values()):
                            out.setdefault("core", {})[key] = "%s:%d" % (os.path.relpath(path, ROOT), n)
                    where = "%s:%d" % (os.path.relpath(path, ROOT), n)
                    for lit in LITERAL.findall(raw if not raw.lstrip().startswith("#") else ""):
                        if KEY.match(lit):
                            out.setdefault(owner, {}).setdefault(lit, where)
                    m = YAML_FIELD.match(raw)
                    if not m:
                        continue
                    s = yaml_scalar(m.group(2))
                    if s and not KEY.match(s) and not NUMBER.match(s):
                        NOT_KEYS.append("%s: %s" % (where, s))
    return out


SCHEMA = os.path.join("src", "shared", "content", "content_schema.gd")
KINDS = os.path.join("src", "shared", "content", "schema")
FORM = os.path.join("src", "client", "ui", "editor", "record_form.gd")


def _schema_fields(path, const):
    """[field] of the mapping `const` of script `path`: its keys at one tab, for a group those its fields had before it (`old`):
    their phrases kept those names."""
    with open(os.path.join(ROOT, path), encoding="utf-8") as fh:
        text = fh.read()
    body = text[text.index("const %s := {\n" % const):]
    out = []
    for line in body[:body.index("\n}")].split("\n"):
        m = re.match(r'(\t\t?)"([a-z_]+)": \{"type": "([a-z]+)', line)
        old = re.search(r'"old": "([a-z_]+)"', line)
        if m and m.group(1) == "\t" and m.group(3) != "group":
            out.append(m.group(2))
        elif m and m.group(1) == "\t\t" and old:
            out.append(old.group(1))
    return out


def field_phrases():
    """{phrase: where} of the content editor's field names (FieldNames.of): for every field of
    every kind of the schema, its COMMON ones too, but the ones RecordForm.HIDDEN leaves out,
    `[field.<kind>.<field>]` and its `.about` line."""
    with open(os.path.join(ROOT, FORM), encoding="utf-8") as fh:
        hidden = re.search(r"^const HIDDEN := \[(.*)\]", fh.read(), re.M).group(1)
    hidden = re.findall(r'"([a-z_]+)"', hidden)
    common = _schema_fields(SCHEMA, "COMMON")
    out = {}
    for file in sorted(os.listdir(os.path.join(ROOT, KINDS))):
        if not file.endswith("_schema.gd"):
            continue
        path = os.path.join(KINDS, file)
        for f in _schema_fields(path, "FIELDS") + common:
            if f not in hidden:
                key = "[field.%s.%s" % (file[:-len("_schema.gd")], f)
                out.setdefault(key + "]", path)
                out.setdefault(key + ".about]", path)
    return out


def wanted():
    """{lang file dir: {phrase: where}}: every phrase and the folder whose lang/ holds it."""
    out = {"core": code_phrases()}
    for k, v in list(field_phrases().items()) + list(pattern_phrases().items()):
        out["core"].setdefault(k, v)
    for owner, phrases in content_phrases().items():
        out.setdefault(owner, {})
        for k, v in phrases.items():
            out[owner].setdefault(k, v)
    return out


def lang_path(owner, code):
    return os.path.join(CONTENT, owner, "lang", code + ".yaml")


def quote(s):
    return json.dumps(s, ensure_ascii=False)


def read_lang(path):
    """{key: phrase} of a lang file written by this tool (one `"key": "value"` a line)."""
    out = {}
    if not os.path.exists(path):
        return out
    with open(path, encoding="utf-8") as fh:
        for n, raw in enumerate(fh, 1):
            line = raw.strip()
            if not line or line.startswith("#"):
                continue
            m = re.match(r'^("(?:[^"\\]|\\.)*")\s*:\s*("(?:[^"\\]|\\.)*")\s*$', line)
            if not m:
                raise ValueError("%s:%d: expected \"key\": \"phrase\"" % (os.path.relpath(path, ROOT), n))
            out[json.loads(m.group(1))] = json.loads(m.group(2))
    return out


def twice(path):
    """The keys the lang file at `path` gives twice: the game refuses the whole file then (Yaml) and shows its keys."""
    seen, out = set(), []
    if os.path.exists(path):
        with open(path, encoding="utf-8") as fh:
            for raw in fh:
                m = re.match(r'^("(?:[^"\\]|\\.)*")\s*:', raw.strip())
                if m and m.group(1) in seen:
                    out.append(m.group(1))
                elif m:
                    seen.add(m.group(1))
    return out


def write_lang(path, phrases, keep):
    """Writes `phrases` ({key: where}) with the translations in `keep`, grouped by file."""
    by_file = {}
    for k, where in phrases.items():
        by_file.setdefault(where.rsplit(":", 1)[0], []).append(k)
    lines = ["# Phrases of the game in this language (src/shared/content/lang.gd); written by",
             "# tools/lang_check.py --write: fill the empty ones, keep %s %d in their order."]
    for f in sorted(by_file):
        lines.append("")
        lines.append("# " + f)
        for k in by_file[f]:
            lines.append("%s: %s" % (quote(k), quote(keep.get(k, ""))))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as fh:
        fh.write("\n".join(lines) + "\n")


def formats(s):
    return [f for f in FORMAT.findall(s) if f != "%%"]


def main(argv):
    want = wanted()
    if "--missing" in argv:
        code = argv[argv.index("--missing") + 1]
        out = {}
        for owner, phrases in want.items():
            have = read_lang(lang_path(owner, code))
            for k, where in phrases.items():
                if not have.get(k):
                    out[k] = os.path.relpath(lang_path(owner, code), ROOT)
        print(json.dumps(out, ensure_ascii=False, indent=1))
        return 0
    if "--unused" in argv:
        # The keys of the English files that nothing in the code or the mods' data asks for (`--write` drops them).
        count = 0
        for owner, phrases in want.items():
            try:
                have = read_lang(lang_path(owner, SOURCE))
            except ValueError:
                continue
            for k in have:
                if k not in phrases:
                    print("unused: %s (%s)" % (quote(k), os.path.relpath(lang_path(owner, SOURCE), ROOT)))
                    count += 1
        print("lang: %d unused keys" % count)
        return 0
    if "--write" in argv:
        code = argv[argv.index("--write") + 1]
        for owner, phrases in want.items():
            path = lang_path(owner, code)
            write_lang(path, phrases, read_lang(path))
        return 0
    strict = argv[argv.index("--strict") + 1].split(",") if "--strict" in argv else []
    bad = 0
    for g in glued():
        print("glued, not a line: " + g)
        bad += 1
    for g in russian_in_code():
        print("text in the code, not a key: " + g)
        bad += 1
    for g in NOT_KEYS:
        print("a title or description that is no key: " + g)
        bad += 1
    total = sum(len(p) for p in want.values())
    english = {}
    for owner in want:
        try:
            english.update(read_lang(lang_path(owner, SOURCE)))
        except ValueError:
            pass
    for code in LANGS:
        lacks = 0
        files = 0
        for owner, phrases in want.items():
            path = lang_path(owner, code)
            try:
                have = read_lang(path)
            except ValueError as e:
                print(e)
                bad += 1
                continue
            files += os.path.exists(path)
            for k in twice(path):
                print("%s: %s is given twice" % (os.path.relpath(path, ROOT), k))
                bad += 1
            for k, v in have.items():
                if v and code != SOURCE and k in english and formats(english[k]) != formats(v):
                    print("%s: %s keeps not the English %s: %s" % (os.path.relpath(path, ROOT), quote(k),
                                                                     " ".join(formats(english[k])), quote(v)))
                    bad += 1
            lacks += sum(1 for k in phrases if not have.get(k))
        if files:
            print("%s: %d of %d phrases" % (code, total - lacks, total))
            if code in strict and lacks:
                bad += 1
    print("lang: %d phrases, %d problems" % (total, bad))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
