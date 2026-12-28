"""Writes the index docs/ keeps of what the code holds and the README's news, and checks the docs
against the repository:

    python3 tools/doc_index.py            writes docs/generated/code-index.md, the news of README.md, README_RU.md
    python3 tools/doc_index.py --check    fails when it is stale or a doc names a missing file
    python3 tools/doc_index.py uses PATH  prints what loads the script PATH and what it loads
    python3 tools/doc_index.py untested [N]  the scripts of src/ over N lines (300) no test names

The code index lists every script, shader and tool with the first sentence of its own
description (the first `##` block of a .gd, the first comment of a shader, the docstring of
a .py), by folder, and which folders of src/ load which. It keeps no line counts or numbers
of users, so a change has to add, move or describe a file to make it stale. The register of
the content's records (docs/generated/content-index.md) is written by tools/content_report.gd,
which loads the data as the game does. The README's news are the weeks of docs/WEEKLY_NEWS.md
(tools/readme_news.py). The check also reads the Markdown pages of the root (ROOT_DOCS), docs/ and
the mods' READMEs for paths of the repository (a file or a folder/ under src/, content/...
and markdown links) and fails on one that does not exist; the audit reports under
docs/history/audit/ and docs/reports/ name the paths of before on purpose and are left out. CI runs --check; run the
script without arguments after adding, moving or describing a file and after a change of
docs/WEEKLY_NEWS.md. Run from the repo root.
"""

import os
import re
import subprocess
import sys

import readme_news

CODE_INDEX = "docs/generated/code-index.md"
ROOT_DOCS = ("CLAUDE.md", "README.md", "README_RU.md", "ROADMAP.md", "ROADMAP_RU.md")
CODE_DIRS = ("src/", "tests/", "tools/", "shaders/")
CODE_EXT = (".gd", ".gdshader", ".gdshaderinc", ".py", ".mjs", ".sh")
# Paths the docs name on purpose that do not exist (none now; folders a plan promises).
MISSING_OK: set = set()
PATH = re.compile(r"(?<![\w/.-])((?:src|tools|tests|shaders|content|assets|scenes|docs|\.github)/[A-Za-z0-9_./-]*)")
LINK = re.compile(r"\]\(([^)\s#]+)(?:#[^)]*)?\)")
LOAD = re.compile(r'(?:preload|load|extends)\s*\(?\s*"res://([^"]+\.(?:gd|tscn))"')
# A scene or resource names its scripts by path (ext_resource ... path="res://x.gd").
SCENE_LOAD = re.compile(r'path="res://([^"]+\.gd)"')
SENTENCE = 200
# The drawings kept as data (tools/art/<topic>/: modules of rows of letters and the generators that read them) are
# listed by their folder, with the first sentence of its README after the title.
# The folders of drawings as Godot scripts (icons/, voxels/, player/, things/) are listed file by file.
DATA_ART = re.compile(r"^(tools/art/(?!(?:icons|voxels|player|things)/)[^/]+/)")


def tracked() -> list:
    # New files count before they are committed; ignored ones (caches, builds) never do.
    out = subprocess.run(["git", "ls-files", "--cached", "--others", "--exclude-standard"],
                         capture_output=True, text=True, check=True).stdout
    return sorted({p for p in out.splitlines() if os.path.exists(p)})


def read(path: str) -> str:
    with open(path, encoding="utf-8") as f:
        return f.read()


def first_sentence(text: str) -> str:
    text = " ".join(text.split())
    # A sentence ends at a stop before a capital letter or the end, not at `--path .`.
    m = re.search(r"[.!?](?=\s+[A-ZА-ЯЁ(\"'`]|$)", text)
    if m:
        text = text[:m.start() + 1]
    if len(text) > SENTENCE:
        text = text[:SENTENCE].rsplit(" ", 1)[0] + "…"
    return text.replace("|", "\\|")


def describe(path: str) -> str:
    lines = read(path).splitlines()
    block = []
    if path.endswith(".gd"):
        for line in lines:
            if line.startswith("##"):
                block.append(line[2:].strip())
            elif block:
                break
    elif path.endswith((".gdshader", ".gdshaderinc", ".mjs")):
        for line in lines:
            s = line.strip()
            if s.startswith("//"):
                block.append(s[2:].strip())
            elif block or (s and not s.startswith("shader_type") and not s.startswith("render_mode")):
                break
    elif path.endswith(".py"):
        m = re.search(r'"""(.*?)(?:"""|\n\n)', read(path), re.DOTALL)
        if m:
            block = [m.group(1)]
    elif path.endswith(".sh"):
        for line in lines[1:]:
            if line.startswith("#"):
                block.append(line[1:].strip())
            elif block:
                break
    return first_sentence(" ".join(block)) if block else "(no description)"


def folder(path: str) -> str:
    parts = path.rstrip("/").split("/")
    return "/".join(parts[:3] if parts[0] == "src" and len(parts) > 3 else parts[:-1])


def loads(files: list) -> dict:
    edges = {}
    for f in files:
        if f.endswith(".gd"):
            edges[f] = sorted(set(LOAD.findall(read(f))))
        elif f.endswith((".tscn", ".tres")):
            edges[f] = sorted(set(SCENE_LOAD.findall(read(f))))
    return edges


def describe_folder(d: str) -> str:
    text = read(d + "README.md") if os.path.exists(d + "README.md") else ""
    paragraph = []
    for line in text.splitlines():
        if line.startswith("#"):
            continue
        if line.strip():
            paragraph.append(line.strip())
        elif paragraph:
            break
    return first_sentence(" ".join(paragraph)) if paragraph else "(no description)"


def code_index(files: list) -> str:
    code = sorted({DATA_ART.match(f).group(1) if DATA_ART.match(f) else f
                   for f in files if f.startswith(CODE_DIRS) and f.endswith(CODE_EXT)})
    out = ["# Code index", "", "Generated by `python3 tools/doc_index.py`; do not edit. Each script with the first",
           "sentence of its own description. Who loads a script: `python3 tools/doc_index.py uses <path>`.", ""]
    current = None
    for f in code:
        d = folder(f)
        if d != current:
            out += ["", "## " + d, ""]
            current = d
        out.append("- `%s`: %s" % (f, describe_folder(f) if f.endswith("/") else describe(f)))
    out += ["", "## Folders of src/ and what they load", "",
            "| Folder | Loads scripts from |", "|---|---|"]
    by_folder = {}
    for a, bs in loads(files).items():
        if not a.startswith("src/"):
            continue
        for b in bs:
            if b.startswith("src/") and folder(b) != folder(a):
                by_folder.setdefault(folder(a), set()).add(folder(b))
    for d in sorted({folder(f) for f in code if f.startswith("src/")}):
        out.append("| `%s` | %s |" % (d, ", ".join("`%s`" % b for b in sorted(by_folder.get(d, []))) or "—"))
    return "\n".join(out).replace("\n\n\n", "\n\n") + "\n"


def docs(files: list) -> list:
    return [f for f in files if f.endswith(".md") and not f.startswith(("docs/history/audit/", "docs/reports/", "docs/generated/"))
            and (f in ROOT_DOCS or f.startswith("docs/") or re.match(r"content/.*README\.md$", f))]


def broken_paths(files: list) -> list:
    out = []
    for doc in docs(files):
        for n, line in enumerate(read(doc).splitlines(), 1):
            for p in PATH.findall(line.replace("res://", " ")):
                p = re.sub(r":[\d-]+$", "", p.rstrip(".,;)"))
                # A file (a dot in its name) or a folder (a slash at the end): `tools/torch` is a bundle.
                named = p.endswith("/") or "." in p.rsplit("/", 1)[-1]
                if not named or any(c in p for c in "<>*{}%") or p in MISSING_OK:
                    continue
                if not os.path.exists(p):
                    out.append("%s:%d: no `%s`" % (doc, n, p))
            for link in LINK.findall(line):
                if re.match(r"[a-z]+:", link):
                    continue
                target = os.path.normpath(os.path.join(os.path.dirname(doc), link))
                if not os.path.exists(target):
                    out.append("%s:%d: broken link `%s`" % (doc, n, link))
    return out


def uses(path: str, files: list) -> None:
    edges = loads(files)
    print("%s loads:" % path)
    for b in edges.get(path, []):
        print("  " + b)
    print("loaded by:")
    for a, bs in sorted(edges.items()):
        if path in bs:
            print("  " + a)


def untested(files: list, least: int) -> None:
    """The map of coverage there is without line coverage (no plugins, audit TEST-9): each
    script of src/ over `least` lines that no file under tests/ names, with the nearest
    script loading it that a test does name (how a test reaches it, if at all)."""
    tests = "\n".join(read(f) for f in files if f.startswith("tests/"))
    edges = loads(files)
    by = {}
    for a, bs in edges.items():
        for b in bs:
            by.setdefault(b, []).append(a)

    def reached(path: str) -> str:
        seen, todo = {path}, [path]
        while todo:
            nxt = []
            for p in todo:
                for a in sorted(by.get(p, [])):
                    if a in seen:
                        continue
                    if a in tests:
                        return a
                    seen.add(a)
                    nxt.append(a)
            todo = nxt
        return ""

    rows = []
    for f in files:
        if f.startswith("src/") and f.endswith(".gd") and f not in tests:
            n = read(f).count("\n")
            if n > least:
                rows.append((n, f))
    for n, f in sorted(rows, reverse=True):
        via = reached(f)
        print("%5d  %s%s" % (n, f, "  (via %s)" % via if via else "  (no test reaches it)"))
    print("%d scripts over %d lines that no test names" % (len(rows), least))


def main() -> None:
    files = tracked()
    if len(sys.argv) > 2 and sys.argv[1] == "uses":
        uses(sys.argv[2], files)
        return
    if len(sys.argv) > 1 and sys.argv[1] == "untested":
        untested(files, int(sys.argv[2]) if len(sys.argv) > 2 else 300)
        return
    wanted = {CODE_INDEX: code_index(files), **readme_news.wanted()}
    stale = [p for p, text in wanted.items() if not os.path.exists(p) or read(p) != text]
    if len(sys.argv) > 1 and sys.argv[1] == "--check":
        problems = ["%s is stale: run python3 tools/doc_index.py" % p for p in stale]
        problems += ["%s: no week of the README shows it: delete it and its line in docs/WEEKLY_NEWS.md" % p
                     for p in readme_news.left_over()]
        problems += broken_paths(files)
        for p in problems:
            print(p)
        print("docs: %d problems" % len(problems) if problems else "docs OK")
        sys.exit(1 if problems else 0)
    for p in stale:
        os.makedirs(os.path.dirname(p) or ".", exist_ok=True)
        with open(p, "w", encoding="utf-8") as f:
            f.write(wanted[p])
        print("wrote " + p)
    if not stale:
        print("nothing to write: all is fresh")


if __name__ == "__main__":
    main()
