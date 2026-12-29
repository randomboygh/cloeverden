"""Keeps the engine and the game on the device, so that an update brings only what changed in it.

GitHub Pages lets a browser keep a file for ten minutes and then asks it again by a tag
made of the file's time and size. Every deploy writes every file anew, so the engine's
9 MB (38 MB unpacked) came by the network again after each merge, several times a day,
though its bytes change only with an engine upgrade: on the phone that was 2.7 s of the
start's 8.8 (2026-11-01, «Загрузка»: «wasm 9.0 МБ по сети»).

So the engine's files (index.js, index.wasm and the two audio worklets) are named by their
content, `engine-<hash>.*`, and the page asks for them by that name and for the game's pck
by its own (`mainPack`). Any of them changed is a new name of all four, so a page never runs
an old engine with a new game. The page's own `fetch`, which the engine's loader uses for the
wasm, keeps the wasm in the browser's Cache Storage and answers from there; the caches of
other engines are dropped (web_cache.js, set before the engine's script).

The wasm is kept under a name of its own bytes, `wasm-<hash>`, not under the one it is asked
by: tools/web_patch.py changes index.js with many a fix of the web build (five times in the
week of 2026-12-22), and each time all four files have a new name. Kept by that name, the wasm
came by the network again with not a byte of it changed: 9 of a phone's 37 MB, 12 of the 56 s
to its menu (0.6.2030, 2026-12-29).

The game's pack (32 MB, 28 over the network) is new with every version, some twenty a day, and
nearly all of its bytes are those of the version before. So it is cut into parts as well
(`pack_parts`), each a file of the site named by its bytes, `parts/<hash>.pck`, and the page
holds their list. The page keeps the last pack whole in Cache Storage with its own list, takes
from it the parts both lists name and asks the network for the others. index.pck stays on the
site for the first start and for whatever goes wrong. Two builds of one commit are the same
byte for byte (2026-12-29), or this would not work.

The first try (#304) kept it by a service worker: the engine came from the cache, but on
the phone the page itself then came 10 s late (2026-11-01, «страница 10.4»), as every
navigation of the site waited for the worker to start. So there is no worker now:
engine.sw.js stays only as one that removes itself from the phones it was installed on,
and the page unregisters it too.

Run it after tools/web_patch.py (which changes index.js). It fails when the export's page or
pack is not the one it knows, so an engine upgrade is noticed. tests/web_cache_test.mjs plays the
page's part of it.

    python3 tools/web_cache.py [build/web]
"""

import hashlib
import re
import struct
import sys
from pathlib import Path

# The engine's files the export writes, by their part after "index".
PARTS = [".js", ".wasm", ".audio.worklet.js", ".audio.position.worklet.js"]
SW = "engine.sw.js"
# The page's script (web_cache.js), after what this build is: the name its wasm is kept by, its pack's and the pack's parts.
KEEPER = """<script>window.cloeverden_wasm_kept='%s';window.cloeverden_pack={name:'%s',parts:'%s'};</script>
<script>%s</script>
"""

# The pack's parts, a file each beside the page. Small files side by side go together, from SMALL bytes on up to the
# first file whose name says so (its hash, one of two) and never past LARGE: a changed file moves no other's border. A
# file over BIG is cut at its own content as well, wherever two bytes in a row say so (some 16 KB apart), so a change
# inside content_cache.bin (7 MB) leaves most of its parts as they were. Chosen on 0.6.2009 against 0.6.2030 (13 hours,
# every card's picture anew: 522 parts, 9.9 of 27.9 MB) and on two versions in a row (12 parts, 0.6 MB); smaller ones
# save another tenth and ask for twice as many files.
PARTS_DIR = "parts"
SMALL = 8192
LARGE = 32768
BIG = 65536
BORDER = re.compile(rb"[\x40-\x43]\x9d")

# Replaces the worker #304 installed: it unregisters itself and handles no fetch.
WORKER = """'use strict';
// Written by tools/web_cache.py: the engine is no longer kept by a worker (every visit
// waited for it to start); this one removes itself.
self.addEventListener('install', function () {
	self.skipWaiting();
});
self.addEventListener('activate', function (e) {
	e.waitUntil(self.registration.unregister());
});
"""


def swap(text: str, old: str, new: str) -> str:
    if text.count(old) != 1:
        sys.exit("web_cache: %r is not once in index.html: the export changed, check tools/web_cache.py" % old)
    return text.replace(old, new)


def pack_files(pack: bytes) -> tuple[list[tuple[int, int, str]], int]:
    """The files of the pack by their place in it (start, bytes, path), and where its list of them starts."""
    version = struct.unpack_from("<I", pack, 4)[0] if pack[:4] == b"GDPC" else 0
    if version != 3:
        sys.exit("web_cache: index.pck is not a pack of version 3: the engine changed, check tools/web_cache.py")
    base, index = struct.unpack_from("<QQ", pack, 24)
    at = index + 4
    files = []
    for _ in range(struct.unpack_from("<I", pack, index)[0]):
        length = struct.unpack_from("<I", pack, at)[0]
        at += 4 + length
        start, size = struct.unpack_from("<QQ", pack, at)
        files.append((base + start, size, pack[at - length:at].rstrip(b"\0").decode()))
        # Past the start, the size, the md5 and the flags.
        at += 36
    return sorted(files), index


def pack_parts(pack: bytes) -> list[bytes]:
    """The pack cut into its parts, in order: together they are the pack, byte for byte."""
    files, index = pack_files(pack)
    at = files[0][0] if files else index
    cuts = {0, at, index, len(pack)}
    for i, (start, size, path) in enumerate(files):
        end = files[i + 1][0] if i + 1 < len(files) else max(index, start + size)
        if size > BIG:
            cuts.add(start)
            at = start
            for border in BORDER.finditer(pack, start, start + size):
                if border.end() - at >= SMALL:
                    at = border.end()
                    cuts.add(at)
        elif end - at < LARGE and (end - at < SMALL or hashlib.md5(path.encode()).digest()[0] & 1):
            continue
        cuts.add(end)
        at = end
    places = sorted(cuts)
    return [pack[a:b] for a, b in zip(places, places[1:])]


def main() -> None:
    out = Path(sys.argv[1] if len(sys.argv) > 1 else "build/web")
    files = [out / ("index" + p) for p in PARTS]
    for f in files:
        if not f.is_file():
            sys.exit("web_cache: no %s" % f)
    digest = hashlib.sha256()
    for f in files:
        digest.update(f.read_bytes())
    engine = "engine-" + digest.hexdigest()[:12]
    kept = "wasm-" + hashlib.sha256((out / "index.wasm").read_bytes()).hexdigest()[:12]
    pack = (out / "index.pck").read_bytes()
    parts = [(hashlib.sha256(part).hexdigest()[:12], part) for part in pack_parts(pack)]
    (out / PARTS_DIR).mkdir(exist_ok=True)
    for name, part in parts:
        (out / PARTS_DIR / (name + ".pck")).write_bytes(part)
    listed = ",".join("%s %d" % (name, len(part)) for name, part in parts)
    script = Path(__file__).with_suffix(".js").read_text(encoding="utf-8")
    keeper = KEEPER % (kept, "pack-" + hashlib.sha256(pack).hexdigest()[:12], listed, script)
    for f, p in zip(files, PARTS):
        f.rename(out / (engine + p))

    page = out / "index.html"
    html = page.read_text(encoding="utf-8")
    html = swap(html, '<script src="index.js"></script>', keeper + '<script src="%s.js"></script>' % engine)
    html = swap(html, '"executable":"index"', '"executable":"%s","mainPack":"index.pck"' % engine)
    html = swap(html, '"index.wasm":', '"%s.wasm":' % engine)
    page.write_text(html, encoding="utf-8")
    (out / SW).write_text(WORKER, encoding="utf-8")
    print("web_cache: the engine is %s, its wasm kept as %s, the pack in %d parts" % (engine, kept, len(parts)))


if __name__ == "__main__":
    main()
