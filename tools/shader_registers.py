#!/usr/bin/env python3
"""How many registers of a phone's chip the game's longest 3D shaders need, counted without a phone.

    python3 tools/shader_registers.py --build             once, 2 to 4 minutes, Ubuntu: Mesa's compiler for the Adreno
    python3 tools/shader_registers.py <godot> [shader …]  seconds; fails on a shader that needs more than LIMIT

An Adreno keeps 48 registers of four numbers for a pixel, and what a shader holds beyond them goes through memory. The
ground (world.gdshader) held 50 in v0.6.1670 and stood still, 56 in v0.6.1716 and flickered on an Adreno 840
(docs/systems/rendering/pitfalls.md); no picture made here showed it. The count is that of Mesa's compiler, the phone's
own is another: it is a measure to compare versions by, so LIMIT is the count of the last version known to be good.

A shader is a name in shaders/, with the defines of a copy the game makes of it: tree_volume:TUBES. The compiler is
Mesa's Vulkan driver for these chips over a stand-in for the kernel's; it draws nothing. It is kept in ~/.cache/adreno
(ADRENO=dir for another place), built of one fixed version of Mesa so that the numbers of two days can be set side by side.
"""
from __future__ import annotations
import concurrent.futures
import hashlib
import os
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
HOME = pathlib.Path(os.environ.get("ADRENO", pathlib.Path.home() / ".cache" / "adreno"))
DRIVER = HOME / "libvulkan_freedreno.so"
KERNEL = HOME / "libfreedreno_noop_drm_shim.so"
LIMIT = 50.0
SHADERS = ["world", "tree_volume", "tree_volume:TUBES", "grass", "water"]
# The chip asked for: an Adreno 750, the newest this Mesa knows well.
CHIP = "750"
MESA = "https://snapshot.ubuntu.com/ubuntu/20261222T000000Z/pool/main/m/mesa/mesa_25.2.8.orig.tar.xz"
MESA_SHA256 = "097842f3e49d996868b38688db87b006f7d4541e93ce86d2f341d8b3e7be7c93"
PACKAGES = ("gcc g++ python3-venv ninja-build pkg-config bison flex glslang-tools xvfb libdrm-dev libelf-dev zlib1g-dev libzstd-dev"
    " libexpat1-dev libudev-dev libx11-dev libxext-dev libxcb1-dev libx11-xcb-dev libxcb-dri3-dev libxcb-present-dev"
    " libxcb-sync-dev libxcb-xfixes0-dev libxcb-shm0-dev libxcb-randr0-dev libxshmfence-dev libxrandr-dev").split()
OPTIONS = ("buildtype=release vulkan-drivers=freedreno freedreno-kmds=msm gallium-drivers= platforms=x11 glx=disabled egl=disabled"
    " gbm=disabled opengl=false gles1=disabled gles2=disabled llvm=disabled tools=drm-shim video-codecs= valgrind=disabled"
    " libunwind=disabled lmsensors=disabled vulkan-layers=").split()
# What is changed in Mesa: (file, the words there, those in their place).
CHANGES = [
    # The allocator of registers tells what the program needs at its worst place, before they are given out.
    ("src/freedreno/ir3/ir3_ra.c",
        '   ir3_calc_pressure(v, live, &max_pressure);\n   d("max pressure:");\n',
        '   ir3_calc_pressure(v, live, &max_pressure);\n'
        '   if (v->type == MESA_SHADER_FRAGMENT)\n'
        '      fprintf(stderr, "NEEDS %u/%u %.1f\\n", v->shader_id, v->id, max_pressure.full / 8.0);\n'
        '   d("max pressure:");\n'),
    # A fault of Mesa's: of several needless phis in a row only the first was stepped over, an array was left with the
    # instruction of one taken out, and the compiler died of it (signal 11) on the ground with its ores (#1732).
    ("src/freedreno/ir3/ir3_array_to_ssa.c",
        "   if (!reg)\n      return NULL;\n   if (reg->instr->opc == OPC_META_PHI)\n      return reg->instr->data;\n   return reg;\n",
        "   while (reg && reg->instr->opc == OPC_META_PHI && reg->instr->data && reg->instr->data != reg)\n"
        "      reg = reg->instr->data;\n   return reg;\n"),
]


def run(command: list, log: pathlib.Path, **more) -> None:
    """Runs `command`, its words into `log`; where it fails, their end is shown."""
    with open(log, "w") as out:
        code = subprocess.run([str(c) for c in command], stdout=out, stderr=subprocess.STDOUT, **more).returncode
    if code != 0:
        print("".join(open(log, errors="replace").readlines()[-30:]))
        sys.exit(f"{command[0]} failed ({code})")


def build() -> None:
    root = [] if os.geteuid() == 0 else ["sudo"]
    HOME.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as made:
        work = pathlib.Path(made)
        run([*root, "apt-get", "update", "-qq"], work / "log")
        run([*root, "apt-get", "install", "-y", "-qq", "--no-install-recommends", *PACKAGES], work / "log")
        archive = work / "mesa.tar.xz"
        with urllib.request.urlopen(MESA, timeout=120) as answer, open(archive, "wb") as out:
            shutil.copyfileobj(answer, out)
        if hashlib.sha256(archive.read_bytes()).hexdigest() != MESA_SHA256:
            sys.exit(f"{MESA}: not the file it was (its SHA-256 is another)")
        source = work / "mesa"
        source.mkdir()
        run(["tar", "-xJf", archive, "-C", source, "--strip-components", "1"], work / "log")
        for name, before, after in CHANGES:
            text = (source / name).read_text()
            if text.count(before) != 1:
                sys.exit(f"{name}: the words to change are not there, this Mesa is another")
            (source / name).write_text(text.replace(before, after))
        run([sys.executable, "-m", "venv", work / "venv"], work / "log")
        tools = work / "venv" / "bin"
        run([tools / "pip", "install", "-q", "meson==1.13.1", "mako", "pyyaml", "packaging", "setuptools"], work / "log")
        env = {**os.environ, "PATH": f"{tools}:{os.environ['PATH']}"}
        run([tools / "meson", "setup", work / "build", source, *(f"-D{o}" for o in OPTIONS)], work / "log", env=env)
        run(["ninja", "-C", work / "build"], work / "log", env=env)
        shutil.copy(work / "build/src/freedreno/drm-shim" / KERNEL.name, KERNEL)
        shutil.copy(work / "build/src/freedreno/vulkan" / DRIVER.name, DRIVER)
    print(f"built: {DRIVER}")


def count(godot: str, shader: str) -> list:
    """The programs of `shader`'s fragments: (registers, instructions) each, the most demanding first."""
    with tempfile.TemporaryDirectory() as made:
        work = pathlib.Path(made)
        (work / "driver.json").write_text('{"file_format_version": "1.0.0", "ICD": {"library_path": "%s", "api_version": "1.3.0"}}' % DRIVER)
        env = {**os.environ, "XDG_DATA_HOME": made, "XDG_CONFIG_HOME": f"{made}/config", "XDG_CACHE_HOME": f"{made}/cache"}
        command = ["xvfb-run", "-a", "-s", "-screen 0 640x480x24", "env", f"LD_PRELOAD={KERNEL}", f"FD_GPU_ID={CHIP}",
            f"VK_ICD_FILENAMES={work / 'driver.json'}", "MESA_SHADER_CACHE_DISABLE=true", "MESA_VK_WSI_DEBUG=sw", "IR3_SHADER_DEBUG=fs",
            "timeout", "120", godot, "--path", str(ROOT), "--rendering-method", "mobile", "--rendering-driver", "vulkan",
            "--audio-driver", "Dummy", "--resolution", "64x64", "--script", "res://tools/shader_registers.gd", "--", shader]
        told = subprocess.run(command, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, env=env, cwd=ROOT).stdout.decode(errors="replace")
    size = dict(re.findall(r"FRAG prog (\S+): (\d+) instr,", told))
    programs = {(float(need), int(size[p])) for p, need in re.findall(r"NEEDS (\S+) ([\d.]+)", told) if p in size}
    if f"drawn: {shader}" not in told or "SHADER ERROR" in told or not programs:
        wrong = [line for line in told.splitlines() if re.search("error|crash", line, re.I) and "splash" not in line]
        sys.exit(f"{shader}: is not compiled\n" + "\n".join((wrong or told.splitlines())[:12]))
    # (Godot's own small programs, and the light ones its passes for depth are drawn with, say nothing.)
    most = max(length for _, length in programs)
    return sorted((p for p in programs if p[1] > most / 2), reverse=True)


def main() -> int:
    words = sys.argv[1:]
    if words == ["--build"]:
        build()
        return 0
    if not words or words[0].startswith("-"):
        print(__doc__)
        return 1
    if not DRIVER.exists():
        sys.exit(f"no compiler in {HOME}: python3 tools/shader_registers.py --build")
    shaders = words[1:] or SHADERS
    over = 0
    with concurrent.futures.ThreadPoolExecutor(os.cpu_count()) as pool:
        for shader, programs in zip(shaders, pool.map(lambda s: count(words[0], s), shaders)):
            need = programs[0][0]
            over += need > LIMIT
            print(f"{'FAIL: ' if need > LIMIT else ''}{shader}: {need:.1f} registers (at most {LIMIT:.0f}), "
                f"{max(n for _, n in programs)} instructions")
    if over:
        print("Over it a phone may flicker by whole patches: docs/systems/rendering/pitfalls.md tells what makes a shader hold less.")
    return 1 if over else 0


if __name__ == "__main__":
    sys.exit(main())
