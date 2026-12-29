#!/bin/bash
# PROTOTYPE: builds an APK of the game with the server's service and cloudflared in it, as an app of its own beside the
# game (another package id). Not used by CI.
#   prototype/android-server/build.sh <godot> <cloudflared source> <out.apk>
# Needs ANDROID_HOME with platforms;android-35, build-tools;35.0.0, ndk;28.1.13356709, JDK 17+ (JAVA_HOME), Go, the
# export templates' android_source.zip, and the game imported (godot --import).
set -euo pipefail
godot=$1 cf=$2 out=$(realpath -m "$3")
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../.." && pwd)
version=4.5.1.stable
templates=~/.local/share/godot/export_templates/$version
cd "$root"
# cloudflared for Android: with cgo, so names are asked of Android itself (there is no /etc/resolv.conf there).
if [ ! -f build/libcloudflared.so ]; then
	mkdir -p build
	cc=$(ls "$ANDROID_HOME"/ndk/*/toolchains/llvm/prebuilt/linux-x86_64/bin/aarch64-linux-android24-clang | tail -1)
	(cd "$cf" && CGO_ENABLED=1 CC=$cc GOOS=android GOARCH=arm64 GOFLAGS=-mod=mod go build -trimpath \
		-ldflags "-s -w -X main.Version=$(git describe --tags) -extldflags=-Wl,-z,max-page-size=16384" \
		-o "$root/build/libcloudflared.so" ./cmd/cloudflared)
fi
rm -rf android/build
mkdir -p android/build
unzip -q "$templates/android_source.zip" -d android/build
echo "$version" > android/.build_version
touch android/build/.gdignore
# The shadows of Adreno 8xx (tools/android_patch.py), in the engine's library of the .aar.
python3 - <<'P'
import sys, zipfile, os
sys.path.insert(0, "tools")
from android_patch import patch
p = "android/build/libs/release/godot-lib.template_release.aar"
with zipfile.ZipFile(p) as old, zipfile.ZipFile(p + ".new", "w", zipfile.ZIP_DEFLATED, compresslevel=1) as new:
    for i in old.infolist():
        data = old.read(i)
        new.writestr(i, patch(data) if i.filename == "jni/arm64-v8a/libgodot_android.so" else data)
os.replace(p + ".new", p)
P
# The test joins games of main's own code: what a server and a game share is main's but for where cloudflared is looked for.
python3 - <<'P'
import hashlib, json, re, subprocess as sp
git = lambda *a: sp.run(["git", *a], capture_output=True, text=True, check=True).stdout
number = re.search(r"\(#(\d+)\)\s*$", git("log", "-1", "--format=%s", "origin/main")).group(1)
stage = re.search(r'config/version="([^"]+)"', open("project.godot").read()).group(1)
json.dump({"version": "%s.%s+server-test" % (stage, number), "commit": git("rev-parse", "--short", "HEAD").strip(),
    "code": hashlib.sha256(git("ls-tree", "-r", "origin/main", "--", "src/shared", "src/server").encode()).hexdigest()[:16],
    "date": git("log", "-1", "--format=%cs", "origin/main").strip(),
    "merged": git("log", "-1", "--format=%cd", "--date=format-local:%Y-%m-%dT%H:%M:%SZ", "origin/main").strip(),
    "weeks": [], "changes": []}, open("build_info.json", "w"))
P
"$godot" --headless --path . --script res://tools/content_cache.gd
mkdir -p android/build/src/io/github/randomboygh/cloeverden android/build/libs/release/arm64-v8a
cp "$here/ServerService.java" android/build/src/io/github/randomboygh/cloeverden/
cp build/libcloudflared.so android/build/libs/release/arm64-v8a/
python3 - <<'P'
p = "android/build/AndroidManifest.xml"
s = open(p).read()
s = s.replace("    <application", """    <uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE_SPECIAL_USE" />
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
    <uses-permission android:name="android.permission.WAKE_LOCK" />

    <application""", 1)
s = s.replace("    </application>", """        <service
            android:name="io.github.randomboygh.cloeverden.ServerService"
            android:exported="false"
            android:stopWithTask="false"
            android:foregroundServiceType="specialUse">
            <property
                android:name="android.app.PROPERTY_SPECIAL_USE_FGS_SUBTYPE"
                android:value="Keeps a multiplayer game server the player started running for the friends connected to it" />
        </service>
    </application>""", 1)
open(p, "w").write(s)
p = "export_presets.cfg"
s = open(p).read()
head, tail = s.split('name="Android"', 1)
tail = (tail.replace("use_gradle_build=false", "use_gradle_build=true\ngradle_build/compress_native_libraries=true")
	.replace('"io.github.randomboygh.cloeverden"', '"io.github.randomboygh.cloeverden.servertest"')
	.replace('package/name=""', 'package/name="Cloeverden Server Test"'))
open(p, "w").write(head + 'name="Android"' + tail)
P
trap 'git checkout -q export_presets.cfg' EXIT
if [ ! -f build/test.keystore ]; then
	keytool -genkeypair -keystore build/test.keystore -storepass testtest -keypass testtest -alias test -keyalg RSA \
		-keysize 2048 -validity 10000 -dname "CN=Cloeverden test" 2>/dev/null
fi
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=$root/build/test.keystore GODOT_ANDROID_KEYSTORE_RELEASE_USER=test
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=testtest
"$godot" --headless --path . --export-release Android "$out"
