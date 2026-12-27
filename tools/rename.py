"""Renames the game: writes the new name where players and readers see it. Run from the
project folder:

    python3 tools/rename.py "New Name"            change the files, print what changed
    python3 tools/rename.py "New Name" --dry-run  only print what would change

The name lives in one place, `config/name` in project.godot: the main menu, the server's
default title and log, the reports, the window and the web page's title read it, and CI
names the builds by it. This script changes that line, the saves' folder
`config/custom_user_dir_name` (the former one goes to the front of `OldSaves.FORMER` in
src/client/old_saves.gd, which moves the saves at the first start), and the copies code
cannot read: the link preview tags and the PC export paths in export_presets.cfg, and the
name in the README and the docs (not in docs/audit/, docs/planning/, docs/reports/: dated
history). Then it draws the logo, the splash and the icon card again (tools/art/logo/make_logo.py,
tools/make_splash.py, tools/make_icon.py, which take the name from project.godot).

Last it lists the lower-case mentions left: the repository and the web address, the Android
package id, the JavaScript names the page and the game share, the CI artifacts. Each is a
choice of its own (docs/RENAMING.md).
"""

import re
import subprocess
import sys
from pathlib import Path

OLD_FROM = "project.godot"
OLD_SAVES = "src/client/old_saves.gd"
SAVES_DIR = "godot/app_userdata/"
# Text files whose copies of the name are rewritten, besides project.godot.
FILES = ["export_presets.cfg", "README.md", "CLAUDE.md"]
DOCS = "docs"
# Dated history keeps the name of its day; RENAMING.md names the saves' folder.
SKIP = ("docs/audit/", "docs/planning/", "docs/reports/", "docs/generated/", "docs/RENAMING.md")


def current_name() -> str:
	for line in Path(OLD_FROM).read_text(encoding="utf-8").splitlines():
		if line.startswith("config/name="):
			return line.split("=", 1)[1].strip().strip('"')
	sys.exit("project.godot has no config/name")


def replace_name(text: str, old: str, new: str) -> str:
	"""`old` as a whole word, as written and in capitals; never lowercase (addresses, ids)."""
	for a, b in ((old, new), (old.upper(), new.upper())):
		text = re.sub(r"(?<!\w)" + re.escape(a) + r"(?!\w)", b, text)
	return text


def main() -> None:
	args = [a for a in sys.argv[1:] if not a.startswith("--")]
	dry = "--dry-run" in sys.argv
	if len(args) != 1 or not args[0].strip() or '"' in args[0]:
		sys.exit(__doc__)
	new = args[0].strip()
	old = current_name()
	if new == old:
		sys.exit("the game is already called " + old)

	changed = []
	godot = Path(OLD_FROM).read_text(encoding="utf-8")
	godot = godot.replace('config/name="%s"' % old, 'config/name="%s"' % new, 1)
	saves = re.search(r'^config/custom_user_dir_name="(.*)"$', godot, re.M)
	if saves and saves.group(1) != SAVES_DIR + new:
		godot = godot.replace(saves.group(0), 'config/custom_user_dir_name="%s%s"' % (SAVES_DIR, new), 1)
		mover = Path(OLD_SAVES).read_text(encoding="utf-8")
		edits_saves = mover.replace("const FORMER := [", 'const FORMER := ["%s", ' % saves.group(1), 1)
		edits_saves = edits_saves.replace(", ]", "]")
	else:
		edits_saves = None
	paths = [Path(f) for f in FILES] + sorted(Path(DOCS).rglob("*.md"))
	edits = {Path(OLD_FROM): godot}
	if edits_saves is not None:
		edits[Path(OLD_SAVES)] = edits_saves
	for p in paths:
		if str(p).startswith(SKIP) or not p.exists():
			continue
		edits[p] = replace_name(p.read_text(encoding="utf-8"), old, new)
	for p, text in edits.items():
		if text != p.read_text(encoding="utf-8"):
			changed.append(str(p))
			if not dry:
				p.write_text(text, encoding="utf-8")
	print(("would change" if dry else "changed") + ": " + (", ".join(changed) or "nothing"))
	if dry:
		return
	for tool in ("tools/art/logo/make_logo.py", "tools/make_splash.py", "tools/make_icon.py"):
		subprocess.run([sys.executable, tool], check=True)
	left = subprocess.run(["git", "grep", "-n", "-i", old.lower(), "--", ".", ":!docs/audit", ":!docs/planning",
		":!docs/reports", ":!docs/generated", ":!docs/RENAMING*.md", ":!" + OLD_SAVES], capture_output=True, text=True).stdout
	if left.strip():
		print("the former name in lower case (addresses, ids: each a choice, docs/RENAMING.md):\n" + left)
	print("now: python3 tools/doc_index.py, look at assets/ui/logo.png,"
		+ " assets/splash.png and assets/web/og.png, run the checks")


if __name__ == "__main__":
	main()
