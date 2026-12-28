# The Android build

Status: ACTIVE. A Russian copy: [android_RU.md](android_RU.md).

**Purpose.** The game as an Android app (APK, arm64): the same client as in the phone's browser, with single
player (the server inside the game, `local_host.gd`), joining a server and «Create a server» (`menu_pages.gd`
`host_here`): players on the same Wi-Fi join by the phone's address; no tunnel (cloudflared runs only on a computer,
`host_screen.gd` hides «Access from the internet»), and the server stops while the app is in the background. CI builds it on every run and puts
the build of `main` into its GitHub release `v<stage>.<PR>` (`docs/testing/CI_PIPELINE.md`, Releases); it is installed by hand.

**Files**
- `export_presets.cfg`, the preset `Android`: arm64-v8a only, the prebuilt template (no Gradle), the package id
  `package/unique_name`, the icons `launcher_icons/*`, immersive full screen, the permissions `internet` (joining a
  server) and `vibrate` (`vibration.gd`); `package/retain_data_on_uninstall` lets the player keep the saves when
  the app is removed.
- `project.godot`: `display/window/handheld/orientation=6` (the screen turns with the phone, as in the browser),
  `application/config/quit_on_go_back=false`, `rendering/textures/vram_compression/import_etc2_astc=true` (the
  Android export requires it). The phone's screen stays on while the app is in front: the engine's
  `display/window/energy_saving/keep_screen_on` is on by default (a browser is asked by the page: [ui/pitfalls.md](ui/pitfalls.md)).
- `src/client/main.gd` `_notification`: the back button (`NOTIFICATION_WM_GO_BACK_REQUEST`) is the Escape key,
  marked `back`: it closes any open window at once, but in the world with nothing open the pause menu waits for a
  second back within 2 s (`Hud._back_waits`, a toast asks), since a thumb on the stick by the screen's edge starts
  the back swipe by chance. Each back is logged (`back: …`, the journal's `input`).
- `src/client/view/camera/camera_rig.gd` `_safe_rect`: the HUD keeps off the camera cutout
  (`DisplayServer.get_display_safe_area`) and above the keyboard (`DisplayServer.virtual_keyboard_get_height`,
  read ten times a second by `poll_safe_rect`): the app's window keeps its size under the keyboard, so the
  interface moves up as in the browser.
- `assets/app/`: the icons drawn by `tools/art/make_icon.py` (Android's plain, adaptive and one-colour ones, the
  Windows program's `icon.ico`).
- `.github/workflows/build.yml`, the jobs `android` (the export, the artifact `cloeverden-android`) and `release` (the APKs as files of the release); `.github/actions/godot` unpacks the template `android_release.apk`, and `tools/android_patch.py` changes it before the export (below).

**Signing.** A phone installs an APK over the one it has only if both are signed by the same key and the new
version code (`version/code`, CI sets it to the run's number) is greater. The key lives in the repository's
secrets: `ANDROID_KEYSTORE` (the keystore in base64, the key's alias `survivium`, kept inside the keystore from before the rename) and `ANDROID_KEYSTORE_PASSWORD`
(the keystore's and the key's password); CI gives them only to a build of `main`, so an APK of a pull request is
signed by a key of its run and does not install over a release. Without them CI signs with a key made for that run and says so in the
release's text: such an APK must be removed before the next one is installed, and the saves go with it. The
step prints the certificate's SHA-256 to the run's summary.

**What the code sees.** `OS.has_feature("android")`, `"mobile"` are true; `"pc"`, `"web"` are false. So the mods
are read from the copy built in (`ContentFields.find_root`), the screen turns (`CameraRig.turns`), the full
screen setting is hidden (`Settings.can_fullscreen`), sounds play from the start, the «Quit» button closes the
app. `user://` is the app's private folder.

**The package id** (`io.github.randomboygh.cloeverden`) is written only in the preset. Another id is another app,
with no update over the old one and none of its saves: it changed once, with the game's name (2026-12-11, from
`io.github.randomboygh.survivium`, [../RENAMING.md](../RENAMING.md)), before the game was in a store, and
`tools/rename.py` leaves it.

**Files of the shared storage.** Godot 4.5.1's file dialogs on Android (`DisplayServer.file_dialog_show`) give a
path made from the address of the file chosen, and the save dialog deletes the file it made at once; the game may
not write such a path on Android 10 or on a memory card, nor read another app's file there on Android 11+ (a zip
from a browser or another app), and a pick of another app's file through the Downloads or Recent comes back with
no path at all (Godot looks it up in MediaStore, which hides it). So a file the game hands out goes through
MediaStore, and the saves' import opens the system's picker itself and reads the file by the address it answers
with (`AndroidFiles.open_picker`, `picker_answer`: the answer waits in the androidx result registry of Godot's
activity under a request code the game binds there, `src/client/ui/settings/android_files.gd`). The mods' import and the
editor's zip export (`ModImport`) and its picture picks (`PicturePick`) still use Godot's dialogs and the path only. The photo mode's
pictures go into the shared Pictures/<the game> the same way (`AndroidFiles.to_pictures`, MediaStore's images), where
the gallery shows them. A text shared as a file (`Share.file`: the report's «Share») is not left in the Downloads: it
lies in `user://shared`, the last one alone, and Godot's own FileProvider (`<package>.fileprovider`, whose root
`filesRoot` is user://) lends that one file to the app the player picks.

**Local export.** Needs the Android SDK (`platform-tools`, `build-tools` with `apksigner`) and a JDK 17+, their
paths in the editor settings (`export/android/android_sdk_path`, `java_sdk_path`), and a key in
`GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `_USER`, `_PASSWORD`:
`godot --headless --path . --export-release "Android" build/android/cloeverden-android.apk`.

**A crash** leaves no message on a phone: the engine's file log is on for Android
(`debug/file_logging/enable_file_logging.android`), and «Analytics» → «Last run» shows the end of the last run's log
(`RunReport.engine_tail`), after the errors logged before it (`engine_errors`, at most `ENGINE_ERRORS`: a driver
refusing a shader logs it as the world loads, long before the end), under the game's own journal of that run
([logs.md](logs.md)); a run that ended with no close, pause or «Quit» (the file `user://running` left) is a crash,
and the main menu then offers «Send a report» ([logs.md](logs.md) «The report after a crash»); «Testing» → «Debug» has
«Shader check» (`src/client/view/shaders/shader_probe.gd`: each 3D
shader drawn alone, with and without lights; a step the app crashed on is marked so at the next run; its results
are in «Analytics» → «System»); the shader warm-up tells each mix it draws.

**The renderer: Vulkan (Mobile).** The Adreno 840's OpenGL ES driver (the user's phone, 2026-11-12) crashed the app
building any big shader of ours, at random from run to run («Shader check»: stencil, int arrays, varyings and the disk
cache of shaders were each suspected and ruled out), while the browser on the same phone, whose Chrome rewrites shaders
before the driver sees them, draws them. Under Vulkan every step passed and the world loads (2026-11-13), so the Android
app uses the Mobile renderer (`project.godot`: `renderer/rendering_method.mobile="mobile"`, `.web="gl_compatibility"`
keeps the web on Compatibility); a phone without Vulkan falls back to OpenGL by itself
(`rendering_device/fallback_to_opengl3`). The two renderers take colours differently: `common.gdshaderinc` makes the Mobile
one see them as Compatibility does (`SRGB`, `SRGB_HINT`, `COMPAT_ALBEDO`, `COMPAT_COLORS`, [rendering.md](rendering.md));
the sun's light with a shadow, which Compatibility adds in sRGB (in the base pass, as the first light with a shadow), goes through `compat_sun`
(the globals `ambient_light`, `sun_shadowed` set by `sky.gd`); what blends (water, particles) and the torch's and fires'
light with shadows still mix in linear light there. Shots side by side: `cloeverden-builds/general/android/vulkan-colours-*.png`.
Under Vulkan too the Adreno 840 drew no pictured tree at all, standing or falling, once `tree.gdshader` held the
felling's code (#912), while their shadows (`tree_shadow.gdshader`) were drawn (v0.5.912 to v0.5.919; desktop GL
and lavapipe drew them): the felling went to a copy of the shader of its own (`falling`, [chunks.md](chunks.md); the pictures and
both shaders are gone since the trees are drawn in 3D, `tree_volume.gdshader`) and the trees stood again (v0.5.926), but that copy drew no falling tree. Its log (v0.5.929,
«Данные для теста» shows the earlier errors since v0.5.926) said why: `Too many varyings used in shader (29 used,
maximum supported is 28)`. Godot's Mobile renderer keeps 14 varying slots for its own and counts light()'s
varyings too; an Adreno has 28 (min(vertex outputs, fragment inputs) / 4, its fragment inputs 112), and the shader
took 30. `tools/lint.py` `MAX_VARYINGS` holds every 3D shader to 14 ([pitfalls](rendering/pitfalls.md)).

**The engine's shaders are changed.** The template is Godot's own, but for the text of one shader: `tools/android_patch.py`
lays another of the same length over it in the template's library before the export, so no engine is built. The engine
keeps its shaders as plain text there and the phone builds them from it; its cache of built ones goes by the text's hash,
so an update of the game builds them anew by itself. Changed is how a shadow map is read, texel by texel through a plain
sampler instead of the one that compares, which gives wrong shadows on the Adreno 8xx
([pitfalls](rendering/pitfalls.md)); the picture is the same. The tool knows the engine's text by its hash and stops the
build on another one: on an engine upgrade look first whether the phone still needs it. The PC and the browser draw by
another renderer and keep the engine as it is.

**Tests.** No device in CI: the `android` job fails if the export or the signature check fails, or if the APK holds the
engine's shaders unchanged (`tools/android_patch.py --check`); `checks` draws every shader once on Android's renderer
(`shaders_android`, Mesa's Vulkan on the processor) by an engine changed the same way; how it plays is checked on a phone.
