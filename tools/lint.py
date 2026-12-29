#!/usr/bin/env python3
"""Fast checks of the repository that need no Godot, a second or two (CI's `lint` job):

- the project's rules for scripts: no `class_name`, no autoloads, no editor plugins
  (CLAUDE.md: scripts are loaded by `preload` consts and `extends "res://…"`);
- text files: no trailing spaces, no CRLF, a newline at the end, no merge conflict markers;
- every literal `load("res://…")` of a script and every resource a scene or a `.tres` names
  is a file of the repo (a `preload` is checked by tools/parse_check.gd, which compiles);
- no shader declares more than MAX_SAMPLERS samplers, its includes' counted;
- no 3D shader declares more than MAX_VARYINGS varying slots, its includes' and every
  `#ifdef` variant's counted together;
- no shader or include declares a const array at the top level (inside a function instead:
  Godot 4.5's shader parser leaks a global const array's initializer on every parse, seen at
  exit as orphan StringNames and leaked resources);
- no 3D shader or include reads TIME (`game_time` instead: a caster reading TIME redraws every real
  fire or torch shadow each frame, ShadowRefresh);
- no function a shader calls has a parameter or a local named like one of the shader's uniforms, its
  includes' counted (Android's renderer reads the uniform in its place: shader_name_clashes);
- no shader declares a texture that repeats (`repeat_enable`): it is read by its texels, wrapped by hand
  (Qualcomm's driver for the Adreno 8xx reads it without the repeat in some groups of points, REPEATS);
- no shader reads a texture at a place a ?:, an && or an || works out inside the call's brackets
  (Android's renderer gets a program its driver may draw anything with: shader_branches);
- the Python tools compile, the shell scripts parse (`bash -n`), the browser test parses
  (`node --check`, when node is there), the JSON files and the workflows parse;
- the rules in src/shared/game/ roll through dice.gd: no bare randf/randi/randf_range/
  randi_range, and no RandomNumberGenerator.new() not seeded on the next line (audit TEST-4);
- every file a `hand` list names (a bundle.yaml, a mod.yaml, assets/hand.yaml: the art made
  by hand, tools/hand_art.py) exists.

    python3 tools/lint.py          check, print each problem as path:line: what, fail on any
"""
import json
import pathlib
import re
import shutil
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
TEXT = {".gd", ".py", ".sh", ".mjs", ".js", ".yml", ".yaml", ".md", ".json", ".cfg", ".tscn", ".tres",
        ".gdshader", ".gdshaderinc", ".godot", ".txt", ".html", ".svg", ".import"}
# Generated or third-party text (Godot's .import files, the fonts' licence) where trailing
# spaces and the last newline are not ours to keep; Markdown keeps "  " line breaks.
TRAILING_EXEMPT = {".md", ".import", ".svg", ".html", ".txt"}
LOAD = re.compile(r'\b(?:ResourceLoader\.)?load\("(res://[^"%{}]+)"')
## A text measured by the font itself, which sees a key in brackets, not the words shown.
MEASURE = re.compile(r"\.get_(?:multiline_)?string_size\(")
# A line printed by hand in the game's code: the journal does it (docs/systems/logs.md).
PRINT = re.compile(r"(?<![\w.])(print|printerr|print_rich|printraw)\(")
RESOURCE = re.compile(r'path="(res://[^"]+)"')
# A texture declared to repeat: texture() on it needs the repeat of its sampler, and an Adreno 8xx with Qualcomm's driver
# takes another sampler's settings in some groups of points, others each frame (docs/systems/rendering/pitfalls.md).
REPEATS = re.compile(r"^[^/\n]*\buniform\b[^/\n]*\brepeat_enable\b", re.M)
# The samplers a shader may declare, its includes' (common.gdshaderinc) counted, used or
# not: Godot gives each declared sampler a texture unit from 0, and the Compatibility
# renderer keeps the top units for its own (scene.glsl `texunit:-2` the sky, `-3` the
# sun's shadow atlas, ...). WebGL has 16 units, so a 14th sampler shares unit 13 with the
# shadow atlas, the browser refuses the draw and the shader's things vanish (the grass
# after #754); a desktop GL with 32 units and Android's Vulkan do not show it.
MAX_SAMPLERS = 13
SAMPLER = re.compile(r"^\s*(?:global\s+|instance\s+)?uniform\s+(?:\w+\s+)?sampler\w*\s+\w+", re.M)
INCLUDE = re.compile(r'^\s*#include\s+"res://([^"]+)"', re.M)
# The varying slots a 3D shader may declare: each varying one slot (a float as a vec4, a
# matN N, an array its length), the fragment-to-light ones too, which Godot counts though it
# passes them in no slot. Godot's Mobile renderer (Android) starts them at 14
# (scene_shader_forward_mobile.cpp base_varying_index) and refuses a shader past the GPU's
# limit, min(vertex outputs, fragment inputs) / 4: 28 on an Adreno 840, whose fragment
# inputs are 112. Counted over all of a shader's `#ifdef` variants at once (the falling
# trees' copy of the pictured trees' shader took 30, failed to build there and no falling
# tree was drawn, v0.5.912 to v0.5.929; tree_volume.gdshader's TUBES, OUTLINE and CASTER
# copies now). The desktop's 32 and a WebGL's own count (from 0) do not show it.
MAX_VARYINGS = 14
VARYING = re.compile(r"^\s*varying\s+(?:(?:flat|smooth|lowp|mediump|highp)\s+)*(\w+)\s+\w+\s*(?:\[\s*(\d+)\s*\])?\s*;", re.M)
# A const array at a shader's top level (`const vec3 NAME[4] = …`, `const vec3[4] NAME`): its
# initializer is a memnew'd ConstantNode the parser never frees (shader_language.cpp, Godot 4.5).
GLOBAL_CONST_ARRAY = re.compile(r"^const\s+(?:(?:lowp|mediump|highp)\s+)?\w+\s*(?:\[\s*\d*\s*\]\s*\w+|\w+\s*\[)", re.M)
VARYING_SLOTS = {"mat2": 2, "mat3": 3, "mat4": 4}
# The types a declaration in a shader starts with (a struct's name is added as it is met), and the functions Godot
# calls itself (shader_name_clashes).
SHADER_TYPES = {"void", "bool", "int", "uint", "float", "mat2", "mat3", "mat4", "samplerCube", "samplerCubeArray"} \
    | {f"{kind}vec{n}" for kind in ("", "b", "i", "u") for n in (2, 3, 4)} \
    | {f"{kind}sampler{shape}" for kind in ("", "i", "u") for shape in ("2D", "3D", "2DArray")}
SHADER_ENTRIES = ("vertex", "fragment", "light", "start", "process", "sky", "fog")
SHADER_TOKEN = re.compile(r"\w+|[^\w\s]")
# The calls that read a texture, and a choice between two names or numbers, which needs no branch (shader_branches).
TEXTURE_CALL = re.compile(r"\b(?:texture(?:Lod|Grad|Proj|ProjLod|ProjGrad|Gather)?|texelFetch)\s*\(")
PLAIN_CHOICE = re.compile(r"\?\s*[-+]?[\w.]+\s*:\s*[-+]?[\w.]+\s*(?=[,)\]])")


# `var a: Array[T] = x if c else []` (or `a = ... if ... else ...` into a typed array): the
# untyped side aborts the function silently in the game (CLAUDE.md gotchas; 2026-11-30 it
# made every placed thing untouchable in the build mode).
TYPED_TERNARY = re.compile(r"\bvar\s+\w+\s*:\s*Array\[\w+\]\s*=(.*)")
# The same of `return x if c else []` in a function that returns an Array[T] (a road drawn as a room, 2026-12-26).
FUNCTION = re.compile(r"\t*(?:static )?func \w+\(")
RETURN = re.compile(r"\s*return\s(.*)")


# `node.get_meta("x", null)`: a null default is none to Godot, so it errors each time the meta is not set (one set to
# null is taken away): a mirror filled the log so every frame (wall_mirrors.gd, 2026-12-22).
NULL_META = re.compile(r"\.get_meta\([^()]*,\s*null\s*\)")
# A roll of the global generator, which a test cannot repeat (src/shared/game/dice.gd).
CONTENT_ROOT = re.compile(r"FileAccess\.[a-z_]+\([^)]*Content\.ROOT")
GLOBAL_ROLL = re.compile(r"(?<![.\w])(randf|randi|randf_range|randi_range)\(")
NEW_RNG = re.compile(r"RandomNumberGenerator\.new\(\)")
# A colour given to a 3D shader's `SRGB` uniform as a Color: Android's renderer makes it linear on the way and the shader once
# more, darker and redder than on a PC (docs/systems/rendering/rules.md; the dust devils and the foam round a wader, 2026-12-29).
SRGB_UNIFORM = re.compile(r"^\s*uniform\s+(?:\w+\s+)?vec[34]\s+(\w+)\s+SRGB\b", re.M)
UNIFORM_SET = re.compile(r"""(?:set_shader_parameter\(|PixelView\.give\([^&"]*,\s*)&?"(\w+)",\s*(.+)\)""")
AS_VECTOR = re.compile(r"\bpaint[34]\(|\bVector[34]\b")
# A client module reaches Main's modules one step deep (`game.character.count(id)`), never
# through their parts (`game.character.inventory.count`) or private fields (`game.controls._ray`):
# docs/ARCHITECTURE.md «Main and the modules», audit UI-4. A signal's or a vector's last step does not count.
DEEP_GAME = re.compile(r"(?<![\w.])game((?:\.[A-Za-z_]\w*)+)")
LAST_STEP_FREE = {"connect", "disconnect", "emit", "is_connected", "bind", "call", "x", "y", "z"}


def shader_tokens(path: pathlib.Path, seen: set) -> list:
    """A shader's words and signs with its includes' in their places: (token, file, line, whether a macro's)."""
    if path in seen or not path.is_file():
        return []
    seen.add(path)
    out = []
    text = re.sub(r"/\*.*?\*/", lambda m: "\n" * m.group(0).count("\n"), path.read_text(), flags=re.S)
    for n, line in enumerate(text.split("\n"), 1):
        include = INCLUDE.match(line)
        if include:
            out += shader_tokens(ROOT / include.group(1), seen)
            continue
        line = line.split("//")[0]
        macro = line.lstrip().startswith("#")
        if not macro or line.lstrip().startswith("#define"):
            out += [(t, path, n, macro) for t in SHADER_TOKEN.findall(line)]
    return out


def shader_branches(text: str) -> list:
    """The lines of a shader's `text` that read a texture at a place a branch works out inside the call's own brackets:
    a ?: of more than names and numbers, an && or an ||. For Vulkan (Android) glslang splits the call in two there, the
    texture taken before the branch and read after it, which SPIR-V forbids (an OpSampledImage is used in the block
    it is made in; https://github.com/KhronosGroup/glslang/issues/3557): the driver may draw anything, and says nothing.
    The ground's shader did so from v0.6.1696 on, when the ground flickered on an Adreno 840."""
    code = re.sub(r"//[^\n]*", "", re.sub(r"/\*.*?\*/", lambda m: "\n" * m.group(0).count("\n"), text, flags=re.S))
    found = []
    for call in TEXTURE_CALL.finditer(code):
        end, deep = call.end(), 1
        while deep > 0 and end < len(code):
            deep += {"(": 1, ")": -1}.get(code[end], 0)
            end += 1
        if re.search(r"\?|&&|\|\|", PLAIN_CHOICE.sub("", code[call.end():end])):
            found.append(code.count("\n", 0, call.start()) + 1)
    return found


def shader_name_clashes(path: pathlib.Path) -> list:
    """The parameters and the locals of the functions `path` calls that are named like a uniform of it: (file, line,
    function, name, the uniform's file and line). Godot looks a name up among the shader's uniforms first and for Vulkan
    (Android) writes the uniform in its place: where the types differ the shader does not build there (layer_keeps's
    `light` and particle.gdshader's: an APK without a particle, v0.6.1643 to v0.6.1652), where they are the same it draws
    with the wrong number and tells nothing (veil's `fade` and sprite.gdshader's). For OpenGL the two stay apart, so
    neither the browser nor the PC shows it, and Godot refuses only a name that comes after its uniform, never an
    include's before it. Every branch of an #ifdef is read; a function never called is not written out and not told."""
    tokens = shader_tokens(path, set())
    types, uniforms, declared, calls = set(SHADER_TYPES), {}, [], {}
    called = set(SHADER_ENTRIES)
    # How deep in braces and in round or square brackets, and the function (or the struct) being read.
    braces = rounds = 0
    function = ""
    for k, (t, file, n, macro) in enumerate(tokens):
        after = tokens[k + 1][0] if k + 1 < len(tokens) else ""
        if macro:
            # What a macro calls counts as called: where it stands is not looked at.
            if after == "(":
                called.add(t)
            continue
        if t in "([":
            rounds += 1
        elif t in ")]":
            rounds -= 1
        elif t == "{":
            braces += 1
        elif t == "}":
            braces -= 1
        elif t == "struct":
            types.add(after)
            function = ""
        elif t == "uniform":
            # `uniform highp float name : hint = 1.0;`
            j = k + 1
            while tokens[j][0] not in types:
                j += 1
            uniforms[tokens[j + 1][0]] = (tokens[j + 1][1], tokens[j + 1][2])
        elif braces and after == "(":
            calls.setdefault(function, set()).add(t)
        elif t in types:
            j = k + 1
            if tokens[j][0] == "[":  # float[4] name
                while tokens[j][0] != "]":
                    j += 1
                j += 1
            name, name_file, name_line, _ = tokens[j]
            if not braces and not rounds:
                if tokens[j + 1][0] == "(":
                    function = name
            elif function and re.match(r"[A-Za-z_]", name):
                declared.append((name_file, name_line, function, name))
                # `float a = f(x, y), b;`: a local's name after each comma outside of brackets.
                inner = 0
                while braces and inner >= 0 and (inner or tokens[j][0] != ";"):
                    j += 1
                    inner += (tokens[j][0] in "([{") - (tokens[j][0] in ")]}")
                    if tokens[j][0] == "," and not inner:
                        declared.append((tokens[j + 1][1], tokens[j + 1][2], function, tokens[j + 1][0]))
    # The functions reached from those Godot calls.
    waiting = list(called)
    while waiting:
        for f in calls.get(waiting.pop(), ()):
            if f not in called:
                called.add(f)
                waiting.append(f)
    return [(file, n, function, name, *uniforms[name]) for file, n, function, name in declared
            if name in uniforms and function in called]


def ternary_sides(text: str) -> list[str]:
    """What a top-level `x if c else y` chooses between, nothing for any other expression."""
    depth = 0
    text = text.split("#")[0]
    sides: list[str] = []
    for i, ch in enumerate(text):
        if ch in "([{":
            depth += 1
        elif ch in ")]}":
            depth -= 1
        elif depth == 0 and not sides and text.startswith(" if ", i):
            sides.append(text[:i].strip())
        elif depth == 0 and sides and text.startswith(" else ", i):
            sides.append(text[i + len(" else "):].strip())
    return sides


def typed_ternary(line: str) -> bool:
    """Whether `line` sets a typed array from a top-level `x if c else y` (TYPED_TERNARY)."""
    m = TYPED_TERNARY.search(line)
    return m is not None and bool(ternary_sides(m.group(1)))


def untyped_return(line: str) -> bool:
    """Whether `line` returns a top-level `x if c else y` one side of which is a bare `[...]`."""
    m = RETURN.match(line)
    return m is not None and any(side.startswith("[") for side in ternary_sides(m.group(1)))


def tracked() -> list[pathlib.Path]:
    out = subprocess.run(["git", "ls-files", "-z", "--cached", "--others", "--exclude-standard"], cwd=ROOT, capture_output=True, check=True).stdout
    return [ROOT / p for p in out.decode().split("\0") if p]


def main() -> int:
    problems: list[str] = []

    def bad(path: pathlib.Path, line: int, what: str) -> None:
        problems.append(f"{path.relative_to(ROOT)}:{line}: {what}")

    files = [p for p in tracked() if p.is_file()]
    painted = {name for p in files if p.suffix in (".gdshader", ".gdshaderinc") for name in SRGB_UNIFORM.findall(p.read_text())}
    for path in files:
        if path.suffix not in TEXT:
            continue
        data = path.read_bytes()
        if b"\r\n" in data:
            bad(path, data[: data.index(b"\r\n")].count(b"\n") + 1, "CRLF line ending")
        if data and not data.endswith(b"\n") and path.suffix not in TRAILING_EXEMPT:
            bad(path, data.count(b"\n") + 1, "no newline at the end of the file")
        text = data.decode("utf-8", errors="replace")
        rules = path.suffix == ".gd" and (ROOT / "src/shared/game") in path.parents and path.name != "dice.gd"
        lines = text.split("\n")
        returns_typed = False
        for n, line in enumerate(lines, 1):
            if rules and not line.lstrip().startswith("#"):
                if GLOBAL_ROLL.search(line):
                    bad(path, n, "a roll of the global generator: roll with Dice (src/shared/game/dice.gd), so tests can repeat it")
                if NEW_RNG.search(line) and not (n < len(lines) and ".seed = " in lines[n]):
                    bad(path, n, "an RNG seeded by the clock: take Dice.fresh(), or seed it on the next line")
            if path.suffix not in TRAILING_EXEMPT and line != line.rstrip(" \t"):
                bad(path, n, "trailing whitespace")
            if line.startswith(("<<<<<<< ", ">>>>>>> ")) or (line == "=======" and path.suffix != ".md"):
                bad(path, n, "merge conflict marker")
            if path.suffix == ".gd":
                if MEASURE.search(line) and path.as_posix().startswith(str(ROOT / "src")) \
                        and path.name != "ui_style.gd":
                    bad(path, n, "measures a text by hand: UiStyle.text_width / text_lines measure its words, not its key")
                if PRINT.search(line) and path.as_posix().startswith(str(ROOT / "src")) \
                        and path.parent.name != "log" and not line.lstrip().startswith("#"):
                    bad(path, n, "prints by hand: the journal (src/shared/log/journal.gd) keeps and prints the game's lines")
                if typed_ternary(line) and not line.lstrip().startswith("#"):
                    bad(path, n, "a typed array set from `x if c else y`: an untyped side aborts the function at run time; set it, then change it under `if`")
                if FUNCTION.match(line):
                    returns_typed = "-> Array[" in line
                elif returns_typed and untyped_return(line):
                    bad(path, n, "an Array[T] returned from `x if c else []`: the untyped side aborts the function at run time; return it under `if`")
                m = UNIFORM_SET.search(line)
                if m and m.group(1) in painted and not AS_VECTOR.search(m.group(2)) and not line.lstrip().startswith("#"):
                    bad(path, n, f"`{m.group(1)}` is a 3D shader's SRGB colour: give it by PixelView.paint3 / paint4, a Color is made linear twice on Android")
                if NULL_META.search(line) and not line.lstrip().startswith("#"):
                    bad(path, n, "a null default is none to get_meta: it errors when the meta is not set; ask has_meta first")
                if CONTENT_ROOT.search(line) and "src/shared/content/" not in path.as_posix() and not line.lstrip().startswith("#"):
                    bad(path, n, "a mod's file is read through Content (Content.read_file...), never FileAccess at Content.ROOT")
                if path.as_posix().startswith(str(ROOT / "src/client")) and not line.lstrip().startswith("#"):
                    for m in DEEP_GAME.finditer(line.split(" # ")[0]):
                        steps = m.group(1).split(".")[1:]
                        if any(s.startswith("_") for s in steps):
                            bad(path, n, f"game.{'.'.join(steps)}: a private field of another module: ask it by a public function")
                        elif len(steps) > 2 and not (len(steps) == 3 and steps[2] in LAST_STEP_FREE):
                            bad(path, n, f"game.{'.'.join(steps)}: deeper than a module's own function or field: ask the module (UI-4)")
                if re.match(r"\s*class_name\s", line):
                    bad(path, n, "class_name: scripts are found by preload paths, not global names")
                for m in LOAD.finditer(line):
                    if not (ROOT / m.group(1)[len("res://"):]).exists():
                        bad(path, n, f"loads {m.group(1)}, which is not in the repo")
            elif path.suffix in (".tscn", ".tres"):
                for m in RESOURCE.finditer(line):
                    if not (ROOT / m.group(1)[len("res://"):]).exists():
                        bad(path, n, f"names {m.group(1)}, which is not in the repo")
        if path.suffix == ".json":
            try:
                json.loads(text)
            except ValueError as e:
                bad(path, 1, f"not JSON: {e}")

    def samplers(path: pathlib.Path, seen: set) -> int:
        if path in seen or not path.is_file():
            return 0
        seen.add(path)
        text = path.read_text()
        return len(SAMPLER.findall(text)) + sum(samplers(ROOT / m, seen) for m in INCLUDE.findall(text))

    def varyings(path: pathlib.Path, seen: set) -> int:
        if path in seen or not path.is_file():
            return 0
        seen.add(path)
        text = path.read_text()
        n = sum(VARYING_SLOTS.get(m.group(1), 1) * int(m.group(2) or 1) for m in VARYING.finditer(text))
        return n + sum(varyings(ROOT / m, seen) for m in INCLUDE.findall(text))

    for path in files:
        if path.suffix in (".gdshader", ".gdshaderinc"):
            text = path.read_text()
            for m in REPEATS.finditer(text):
                bad(path, text.count("\n", 0, m.start()) + 1, "a texture that repeats: take its texels with texelFetch, wrapped by hand, as noise_at does (an Adreno 8xx loses the repeat, REPEATS in tools/lint.py)")
        if path.suffix == ".gdshader":
            n = samplers(path, set())
            if n > MAX_SAMPLERS:
                bad(path, 1, f"{n} samplers with its includes, at most {MAX_SAMPLERS}: the web build runs out of texture units (MAX_SAMPLERS in tools/lint.py)")
            if re.search(r"^\s*shader_type\s+spatial\b", path.read_text(), re.M):
                n = varyings(path, set())
                if n > MAX_VARYINGS:
                    bad(path, 1, f"{n} varying slots with its includes and all its variants, at most {MAX_VARYINGS}: an Adreno phone does not build it (MAX_VARYINGS in tools/lint.py)")
            for file, n, function, name, uniform_file, uniform_line in shader_name_clashes(path):
                where = f"{uniform_file.relative_to(ROOT)}:{uniform_line}"
                bad(file, n, f"{function}()'s `{name}` is named like a uniform of {path.name} ({where}): Android's renderer reads the uniform in its place; rename one (shader_name_clashes in tools/lint.py)")
        if path.suffix in (".gdshader", ".gdshaderinc"):
            text = path.read_text()
            for n in shader_branches(text):
                bad(path, n, "a branch (?:, &&, ||) inside a texture call: work the place out in a line of its own before it (Android's driver may draw anything with such a program: shader_branches in tools/lint.py)")
            for m in GLOBAL_CONST_ARRAY.finditer(text):
                bad(path, text.count("\n", 0, m.start()) + 1, "a const array at the top level of a shader: declare it inside the function that reads it (Godot 4.5 leaks a global const array's initializer on every parse)")
            if path.suffix == ".gdshaderinc" or re.search(r"^\s*shader_type\s+spatial\b", text, re.M):
                code = re.sub(r"//[^\n]*", "", text)
                for i, line in enumerate(code.split("\n"), 1):
                    if re.search(r"\bTIME\b", line):
                        bad(path, i, "TIME in a 3D shader: read game_time (a caster reading TIME redraws every real fire or torch shadow each frame, ShadowRefresh)")

    project = (ROOT / "project.godot").read_text()
    if re.search(r"^\[autoload\]", project, re.M):
        bad(ROOT / "project.godot", 1, "[autoload]: the project has no autoloads, Main builds the modules")
    if re.search(r"^\[editor_plugins\]", project, re.M):
        bad(ROOT / "project.godot", 1, "[editor_plugins]: the project uses no plugins")

    for path in files:
        if path.suffix == ".py":
            try:
                compile(path.read_text(), str(path), "exec")
            except SyntaxError as e:
                bad(path, e.lineno or 1, f"does not compile: {e.msg}")
        elif path.suffix == ".sh":
            r = subprocess.run(["bash", "-n", str(path)], capture_output=True, text=True)
            if r.returncode != 0:
                bad(path, 1, f"bash -n: {r.stderr.strip()}")
        elif path.suffix in (".mjs", ".js") and shutil.which("node"):
            r = subprocess.run(["node", "--check", str(path)], capture_output=True, text=True)
            if r.returncode != 0:
                bad(path, 1, f"node --check: {r.stderr.strip()}")

    # The art made by hand: each name a `hand` list gives is a file of its folder.
    sys.path.insert(0, str(ROOT / "tools"))
    import hand_art
    for path in files:
        rel = path.relative_to(ROOT).as_posix()
        if path.name in ("bundle.yaml", "mod.yaml", "hand.yaml") and rel.startswith(("content/", "assets/")):
            for name in sorted(hand_art._names(rel)):
                if not (path.parent / name).is_file():
                    bad(path, 1, f"`hand` names {name}, which is not a file of {path.parent.relative_to(ROOT).as_posix()}/")

    try:
        import yaml  # PyYAML is on GitHub's runners; the workflows are checked where it is.
    except ImportError:
        yaml = None
    if yaml is not None:
        for path in files:
            if path.suffix in (".yml", ".yaml") and ".github" in path.parts:
                try:
                    yaml.safe_load(path.read_text())
                except yaml.YAMLError as e:
                    bad(path, 1, f"not YAML: {e}")

    for p in problems:
        print(p, file=sys.stderr)
    print(f"lint: {len(files)} files, {len(problems)} problems")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
