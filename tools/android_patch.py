#!/usr/bin/env python3
"""Changes the engine's shaders inside Godot's Android template before the export takes it.

The engine keeps the text of its shaders in its binary, without their comments, and the phone builds them from there. A
text of the same length laid over it needs no build of the engine: the cache of built shaders goes by the text's hash, so
the phone builds them anew by itself.

What is changed is how the Mobile renderer reads a shadow map. The engine asks a sampler that compares (sampler2DShadow):
the chip reads the four texels round the place, compares each with the depth and gives how much of them is lit. On the
phones of Adreno 8xx with Qualcomm's own driver some groups of 64 or 128 pixels, others each frame, are read through
another picture's sampler; one that does not compare answers 0, and sunlit ground and chests flickered into shadow. Here
the four texels are read one by one, each at its middle by a plain sampler, and the shader compares them itself: the same
picture, four reads in place of one. What an Adreno 840 made of each way in one still scene (2026-12-23), in % of the
picture's points that changed: 64 as the engine asks, 64 the same with the level of detail given, 7 with texelFetch, 3 with
the plain sampler, 3 with the map not read at all. The rest was the noise of the clouds and the ground's patches, read
without its repeat: the game's own shaders see to that (shaders/noise.gdshaderinc, docs/systems/rendering/pitfalls.md).

It fails when the text is not the one it knows, so an engine upgrade is noticed.

    python3 tools/android_patch.py <android_release.apk>    the template, in place: the export after it packs the new text
    python3 tools/android_patch.py <godot> <copy>           a copy of this computer's engine with the same text, to try it
                                                            here (tests/run_all.sh shaders_android)
    python3 tools/android_patch.py --check <game.apk>       fails when a built APK has not the new text
"""

import hashlib
import shutil
import sys
import zipfile
from pathlib import Path

# The Mobile renderer's shader of everything 3D (scene_forward_mobile.glsl, its includes in it) in Godot 4.5.1.
SCENE = "ad5076fe00a8beedc732b2731934f103a2f4612b589354e3bbe794d7cdc0d23b"
# A line of it no other shader has as often: what it is found by.
SCENE_LINE = b"half sample_directional_soft_shadow(texture2D shadow, vec3 pssm_coord, vec2 tex_scale, float taa_frame_count) {"
# The first of the functions that read a shadow map, the last (never called on this renderer, so its room is taken for the
# new one), and what stands after it.
FIRST = b"half sample_directional_pcf_shadow("
AFTER = b"#endif \n\nhalf get_omni_attenuation("
# How the engine asks, `%s` the map, and how many times.
ASKED = b"textureProj(sampler2DShadow(%s, shadow_sampler), "
ASKED_TIMES = {b"shadow": 6, b"shadow_atlas": 2}
READ = b"""half shadow_at(texture2D map, vec4 at) {
	vec2 size = vec2(textureSize(sampler2D(map, SAMPLER_NEAREST_CLAMP), 0));
	vec2 p = at.xy * size - 0.5;
	vec2 a = (floor(p) + 0.5) / size;
	vec2 b = a + 1.0 / size;
	vec4 near = vec4(textureLod(sampler2D(map, SAMPLER_NEAREST_CLAMP), a, 0.0).r,
			textureLod(sampler2D(map, SAMPLER_NEAREST_CLAMP), vec2(b.x, a.y), 0.0).r,
			textureLod(sampler2D(map, SAMPLER_NEAREST_CLAMP), vec2(a.x, b.y), 0.0).r,
			textureLod(sampler2D(map, SAMPLER_NEAREST_CLAMP), b, 0.0).r);
	vec4 lit = vec4(lessThan(near, vec4(min(at.z, 1.0))));
	p = fract(p);
	lit.xy = mix(lit.xz, lit.yw, p.x);
	return half(mix(lit.x, lit.y, p.y));
}

"""
# The library of the template and of a built APK the text lies in.
LIBRARY = "lib/arm64-v8a/libgodot_android.so"


def scene(text: bytes) -> bytes:
    """The scene shader's text with the shadow maps read texel by texel, as long as it was."""
    first, last = text.index(FIRST), text.index(SCENE_LINE)
    after = text.index(AFTER, last)
    new = text[:first] + READ + text[first:last] + text[after:]
    for name, times in ASKED_TIMES.items():
        old = ASKED % name
        if new.count(old) != times:
            sys.exit("the shadow maps are read elsewhere too: look at tools/android_patch.py again")
        new = new.replace(old, b"shadow_at(%s, " % name)
    if len(new) > len(text) or b"sampler2DShadow" in new:
        sys.exit("the new text does not fit the old one's place")
    return new + b"\n" * (len(text) - len(new))


def patch(blob: bytes) -> bytes:
    """The engine's binary with the new text laid over the old one."""
    at = blob.find(SCENE_LINE)
    while at >= 0:
        start, end = blob.rindex(b"\0", 0, at) + 1, blob.index(b"\0", at)
        text = blob[start:end]
        if hashlib.sha256(text).hexdigest() == SCENE:
            return blob[:start] + scene(text) + blob[end:]
        at = blob.find(SCENE_LINE, end)
    sys.exit("the engine's shader of the scene is not the one tools/android_patch.py knows: look at it again")


def main() -> None:
    args = sys.argv[1:]
    if len(args) == 2 and args[0] == "--check":
        with zipfile.ZipFile(args[1]) as apk:
            if apk.read(LIBRARY).count(READ) != 1:
                sys.exit("%s: the engine's shaders are as they came, not as tools/android_patch.py leaves them" % args[1])
        print("%s: the shadow maps are read texel by texel" % args[1])
    elif len(args) == 1:
        template = Path(args[0])
        new = template.with_suffix(".new")
        with zipfile.ZipFile(template) as old, zipfile.ZipFile(new, "w") as out:
            for i in old.infolist():
                data = old.read(i)
                out.writestr(i, patch(data) if i.filename == LIBRARY else data)
        new.replace(template)
        print("%s: the shadow maps are read texel by texel" % template)
    elif len(args) == 2:
        engine = Path(args[1])
        engine.write_bytes(patch(Path(args[0]).read_bytes()))
        shutil.copymode(args[0], engine)
        print("%s: the shadow maps are read texel by texel" % engine)
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
