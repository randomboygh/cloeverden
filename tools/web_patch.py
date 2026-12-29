"""Patches the web export after Godot writes it.

The engine's audio position worklet (index.audio.position.worklet.js) posts a message to
the page for every 128 frames of sound each playing sample makes: some 375 a second a
sound, each an object the page's garbage collector then has to sweep. With the rain, the
fire and the wind playing, that was most of the page's garbage, and the phone stopped for
a major collection of 100-150 ms every few seconds (2026-10-24). The patch posts the
position once every REPORT frames instead, and at once after a reset; the game reads it
only to pick the voice that has played longest (Sound.free_voice).

The engine's sample playback (index.js, GodotAudio.Sample.getAudioBuffer) also copied the
whole sample into a new AudioBuffer at every play, two Float32Arrays and the buffer: a
megabyte and more of garbage a footstep, so the page's memory limit came every few
seconds and each full collection stopped the phone for 45 ms (2026-10-24). An AudioBuffer
may feed any number of source nodes at once and is never written after it is filled, so
the patch hands out the one buffer the sample was registered with.

The engine's own mix goes to the page too, though none of the game's sounds is in it: the browser plays the samples
itself, so what is mixed is silence. In a build without threads the worklet that plays it asked for more every 128
frames, up to 375 times a second, and each answer was a view of the engine's buffer, sent with the whole of it: 16 KB
copied for a kilobyte of silence (2026-12-23, seen in a trace of the page's thread between the game's frames). The
patch has the worklet ask once half of its buffer is played and hands it a piece of its own, which is not copied.

Nor did it loop a looping sound in Web Audio: it waited for the sound to end, and in the
page's own time started it again from where it was first started. So a loop started in
the middle (Sound._fade) played only its end over and over, and each time with a gap as
long as the page was busy: the rain, the wind, the water and the fire came in bursts
(2026-10-24). The patch makes the buffer source loop by itself, without a seam, so it
never ends until it is stopped.

The engine asks the page for the time hundreds of times a frame (clock_time_get), and
each answer was written to the engine's memory as a new BigInt; and it asks whether the
browser runs on a phone or a computer (godot_js_os_has_feature) every frame, and sets the
volume and pitch of each sound playing in the world, each time reading the name of the
feature or the voice into a new string. That was most of what the page made
for its garbage collector while walking (2026-11-08, sampled in headless Chrome), and the
phone stopped for a full collection of 50-130 ms every half a minute or so. The patch
writes the time as two 32-bit halves and finds each name among those read before by a
hash of its bytes, without making a string.

A touch on the page gives the canvas the page's focus, and so takes it from the hidden input
the phone's keyboard types into: the keyboard closed under every touch, a tap on the field
being edited closed it and opened it again, and the screen grew under a finger on a button
by a field, which moved the button away. While the keyboard is up (the visible area lower
than the tallest seen, `window.cloeverden_tabs.up`, src/client/ui/kit/text_field.gd) a touch
leaves the focus with that input; the game lets the field go when a finger lifts off it.
Once the phone puts the keyboard away, a touch focuses the canvas as the engine does: kept
with the input then, the focus opened no keyboard on the next tap (2026-11-10/11, the
phone's browser com.android.browser). The keyboard's inputs are marked not to be filled in,
so the browser's password manager does not offer itself on them, and have 16 px text, so an
iPhone does not zoom into them. An iPhone, and since 2026-12-04 a Xiaomi's MIUI Browser
too, opens the keyboard only for an input focused inside the touch's own handler, and the
engine focuses it a frame later: the finger lifting off a field that asked for the keyboard
focuses the input again (2026-11-11, on every phone since 2026-12-04), and the engine's
second ask for the keyboard, as the field hears the finger lift, leaves the focused input
as it is instead of taking its focus and giving it back. Back from the background the page
has no window focus, and then no input opens the keyboard: the first touch after it is let
through to the browser, which gives the window its focus back, and its click focuses the
keyboard's input once more; the mouse events it makes do not reach the engine (2026-12-05).
The keyboard's input taking the page's focus from the canvas is not told to the engine as its
window losing the focus: told, the engine dropped the press of the tap that opened the
keyboard, so the field missed its first tap and the press went on to the world (2026-12-05).

The engine writes the game's files to the browser's store (IndexedDB) at the start of the
frame after they were written. A page hidden (a phone app sent to the background, the tab
closed) draws no more frames, so a save made as it was hidden stayed in memory and was
lost with the page: up to the 30 s between saves (WA-057). The patch gives the page
`window.cloeverden_fs_sync`, which the game calls after the save it makes when the page is
hidden (src/client/save_game.gd); a sync already under way is waited for, since it may have
listed the files before the save. That is enough for a page hidden and closed later; a page closed or
loaded anew while it is looked at takes the writes to IndexedDB with it, so the files that wait are
kept in localStorage first, till a pass has written them or the next page has put them back
(web_draft.js, 2026-12-29).

The engine also writes to the browser's store once for every frame in which a file was
written, one after another, and each of those passes looks at every file of the store: the
game's save writes a few chunks a frame, so a save every 30 s was a run of passes, each
some 15 ms on a phone before the frame and more in the page's work after it, and their
garbage (2026-11-15, the freeze log's «input» with every «save»). The patch has a pass the
engine asks for wait SYNC_WAIT ms first, so the files of a whole save go in one or two
passes; the game's own sync when the page is hidden does not wait.

The engine's memory (the WebAssembly memory, which only grows) is handed to the page as
`window.cloeverden_wasm`, so the report can tell it beside the page's own heap: a phone's
browser showed the heap at 0.7-1.3 GB and growing, and a release engine counts none of its
own memory (2026-12-15, src/client/ui/debug/gl_watch.gd).

The engine makes some seven GL fences a frame (glFenceSync) and lets go of them a few frames later, but each took a
new number, and the page's tables of GL objects, which all kinds share the numbers of, grew by a place for it for
ever: a million and a half an hour at 60 frames a second (2026-12-22). The patch gives a new
fence the number of one that is gone.

The engine asks for a drawing context whose frames it ends itself, and for that the page gave it a picture of its own to
draw into, copied to the canvas as the frame ended; the canvas was to keep what it held, so the browser copied it once
more for the screen. Before its copy the page asked WebGL whether the scissor is on, which Chrome does not answer from
memory: at the end of every frame the page stood till the browser's graphics process had done all the frame's calls,
instead of working beside it (2026-12-23: 1.3 ms of a 9.8 ms frame in headless Chrome, and a phone's report has 5 of 20 ms
of waiting there). The patch leaves the picture out: the engine draws to the canvas itself, which it covers whole with the
last thing it draws in a frame, so the canvas has nothing to keep and needs no depth.

The things each canvas of a frame draws (a layer, a viewport) go to the graphics card by buffers with room for 2048 of
them here (`rendering/gl_compatibility/item_buffer_size.web`, docs/CONTRIBUTOR_RULES.md). Godot 4.5.1 loses a canvas whose
last thing takes the last place of a buffer (2048 things exactly, 4096, 6144): `RasterizerCanvasGLES3::_render_items`
returns at `if (index == 0)`, with nothing in the buffer begun last, and what filled those before it is neither drawn nor
forgotten. The main menu was an empty grey screen half of the time (2026-12-25: in Italian, at night, in a window 1464 px
wide), and a canvas that draws something after it takes up what was left with buffers of its own, where the engine can
stop: «FATAL: Index p_index = 4 is out of bounds (size() = 4)». The patch lays three bytes over that return in
index.wasm: the function goes on, sends nothing more and draws what it has. To find the place in another engine: a layer
of 2048 rectangles with another layer over it stops it every time, the page's console names the function
(`wasm-function[14865]` in 4.5.1), and in `wasm-objdump -d` (wabt) it is the jump out of the function before the
buffer's number is compared with how many there are, ahead of `glBufferSubData`.

The engine keeps a phone's screen on in the Android app and a computer's on Windows and Linux (the project setting
`display/window/energy_saving/keep_screen_on`, on by default), but in a browser that call of its does nothing: left alone
for a minute, the phone went dark and locked in the middle of the game (the user, 2026-12-22). So the page asks the
browser itself (AWAKE), from its loading on: for the Screen Wake Lock, which the browser lets go of as the page is
hidden, so it is asked for again as the page is shown. An iPhone gives it only to a touch, so while there is none a
touch or a key asks too. Where a browser has no such lock (a page not over https) or gives none, a film does it: a
browser keeps the screen on while a film plays in sight, and a silent one of one still picture plays behind the game,
as large as the page (Chromium leaves small silent ones out) and drawn nowhere. With sound a small one would do, but it
would stop the music the player listens to in another app. `window.cloeverden_awake` tells what keeps the screen on
(«Аналитика → Система», `RunReport.screen_kept`).

It fails when the files are not the ones it knows, so an engine upgrade is noticed.

    python3 tools/web_patch.py [build/web]

Godot's Compatibility renderer builds, the first time a shader is drawn, its four variants
(drawn, drawn many, depth, depth many) with the default specialization, whose defines carry
USE_RADIANCE_MAP, and then the specialization it really draws with. The radiance map is the
sky's, and the game has no Sky (an environment of a plain colour, sky.gd), so those programs
are never drawn: 112 of the 189 a world built in a browser (2026-12-04), at some 130 ms each
in a phone's browser (Adreno 840). The page (web_programs.js, put into it here) never has them built:
the engine hears that they are. A draw call made with one is left out, told as a SHADER ERROR on the
console (the smoke test fails on it) and counted in `window.cloeverden_stubs` (GlWatch). (The engine
binds one of them twice before the menu without drawing with it.)

Those the game does draw with are 60 and more, 16 s of a phone's graphics process (Adreno 840, 2026-12-23), and it
waited for each before the world showed or, the night's, in play. Behind the loading screen the same script has them
built while the world is made: the engine goes on at once, and what it would ask and set of such a program is kept till
the program is there (web_programs.js tells how; `ShaderQueue` asks for them). Their texts stay in the browser's store
(web_texts.js), and the page of the next start has them built before the engine is there; a player's first start finds
them beside the build (first_programs.mjs). `?nostub` in the address turns
all of it off, `?noahead` all but the first.
"""

import json
import re
import sys
from pathlib import Path

# Sound frames between two reports: about a quarter of a second at 48 kHz.
REPORT = 12288

OLD = """		if (parameters['reset'][0] > 0) {
			this.position = 0;
		}

		if (inputs.length > 0) {
			const input = inputs[0];
			if (input.length > 0) {
				this.position += input[0].length;
				this.port.postMessage({ type: 'position', data: this.position });
			}
		}"""

NEW = """		let report = false;
		if (parameters['reset'][0] > 0) {
			this.position = 0;
			report = true;
		}

		if (inputs.length > 0) {
			const input = inputs[0];
			if (input.length > 0) {
				this.position += input[0].length;
				// Patched by tools/web_patch.py: a report every %d frames, not every 128.
				this.unreported = (this.unreported || 0) + input[0].length;
				if (report || this.unreported >= %d) {
					this.unreported = 0;
					this.port.postMessage({ type: 'position', data: this.position });
				}
			}
		}""" % (REPORT, REPORT)


# Where the worklet that plays the engine's own mix tells the page how much it has played, in a build without threads:
# every 128 frames, and once half of what it holds is played (as the mix is asked for, so nothing is lost when a page
# as slow as that lets it run dry).
MIX_READ = """				if (!this.threads) {
					this.port.postMessage({ 'cmd': 'read', 'data': chunk });
				}"""
MIX_READ_HALF = """				if (!this.threads) {
					// Patched by tools/web_patch.py: told once half of the buffer is played, not every 128 frames.
					this.untold = (this.untold || 0) + chunk;
					if (this.untold * 2 >= this.output.buffer.length) {
						this.port.postMessage({ 'cmd': 'read', 'data': this.untold });
						this.untold = 0;
					}
				}"""
# The page's answer: a view of the buffer, sent with the whole of it, and a piece of its own handed over.
MIX_SENT = 'port.postMessage({cmd:"chunk",data:wbuf.subarray(0,tot_sent)});'
MIX_HANDED = 'const sent=wbuf.slice(0,tot_sent);port.postMessage({cmd:"chunk",data:sent},[sent.buffer]);'

# The sample's buffer handed to a new source node: a copy, and the one it has.
COPY = "getAudioBuffer(){return this._duplicateAudioBuffer()}"
SHARED = "getAudioBuffer(){return this._audioBuffer}"

# Where the sample player gives a new source node its sound: when it is made and when it
# starts again.
SOURCE = "this._source.buffer=this.getSample().getAudioBuffer();"
LOOPED = SOURCE + 'this._source.loop=this.getSample().loopMode==="forward";'


# A bus is silent about its effects in a browser: the engine's own mix has none of the samples. The first sound that goes
# through a bus with an echo (default_bus_layout.tres) has it made of the browser's nodes (web_echo.js).
BUS_IN = "getInputNode(){return this._gainNode}"
BUS_ECHO = ("getInputNode(){if(!this._echoed){this._echoed=true;window.cloeverden_echo.join(GodotAudio.ctx,this.getId(),"
    "this._gainNode,this._soloNode)}return this._gainNode}")
LAYOUT = Path(__file__).parent.parent / "default_bus_layout.tres"

# The values of the effects in the engine, which leaves out of the file those that are the same whenever it writes it anew
# (an import does, and so the export's own): audio_effect_delay.h, audio_effect_reverb.h.
DEFAULTS = {
    "AudioEffectDelay": {"feedback_active": False, "feedback_delay_ms": 340.0, "feedback_level_db": -6.0, "feedback_lowpass": 16000.0},
    "AudioEffectReverb": {"predelay_msec": 150.0, "predelay_feedback": 0.4, "room_size": 0.8, "damping": 0.5, "hipass": 0.0, "wet": 0.5},
}


def echoes(layout: str) -> dict:
    """The effects of each bus that has any, by its number: {5: {"delay": {...}, "reverb": {...}}}."""
    effects = {}
    for kind, name, body in re.findall(r'\[sub_resource type="(\w+)" id="(\w+)"\]\n(.*?)(?=\n\[)', layout, re.S):
        if kind not in DEFAULTS:
            sys.exit("%s: web_echo.js knows no %s" % (LAYOUT, kind))
        values = {key: json.loads(value) for key, value in re.findall(r"^(\w+) = (.+)$", body, re.M)}
        effects[name] = ("delay" if kind == "AudioEffectDelay" else "reverb", {**DEFAULTS[kind], **values})
    buses = {}
    for bus, name in re.findall(r'^bus/(\d+)/effect/\d+/effect = SubResource\("(\w+)"\)$', layout, re.M):
        kind, values = effects[name]
        buses.setdefault(int(bus), {})[kind] = values
    return buses


ECHO = "<script>%s\nwindow.cloeverden_echo.buses=%s;</script>\n" % (Path(__file__).with_name("web_echo.js").read_text(),
    json.dumps(echoes(LAYOUT.read_text())))

# The time written as a BigInt, and as two unsigned 32-bit halves (nanoseconds stay below
# 2^53, so the division is exact enough).
CLOCK = "HEAP64[ptime>>3]=BigInt(nsec);return 0}"
CLOCK_HALVES = "HEAPU32[ptime>>2]=nsec>>>0;HEAPU32[(ptime>>2)+1]=Math.floor(nsec/4294967296);return 0}"

# Names the engine hands over (a feature, a playing voice) read into a new string at every
# call, from a buffer made anew each time; then found among those read before by a hash of
# their bytes, and checked byte by byte, without making a string.
KEPT = ("var _keptNames=new Map();function _keptName(p){let h=0,n=0;"
    "while(HEAPU8[p+n]!==0){h=(Math.imul(h,31)+HEAPU8[p+n])|0;n++}"
    "const k=_keptNames.get(h);if(k!==undefined&&k.length===n){let same=true;"
    "for(let i=0;same&&i<n;i++){same=HEAPU8[p+i]===k.charCodeAt(i)}if(same){return k}}"
    "const s=GodotRuntime.parseString(p);if(s.length===n){if(_keptNames.size>1024){_keptNames.clear()}"
    "_keptNames.set(h,s)}return s}")
FEATURE = "function _godot_js_os_has_feature(p_ftr){const ftr=GodotRuntime.parseString(p_ftr);"
FEATURE_KEPT = KEPT + "function _godot_js_os_has_feature(p_ftr){const ftr=_keptName(p_ftr);"
VOLUMES = "function _godot_audio_sample_set_volumes_linear(playbackObjectIdStrPtr,busesPtr,busesSize,volumesPtr,volumesSize){const playbackObjectId=GodotRuntime.parseString(playbackObjectIdStrPtr);"
VOLUMES_KEPT = VOLUMES.replace("GodotRuntime.parseString(", "_keptName(")
PITCH = "function _godot_audio_sample_update_pitch_scale(playbackObjectIdStrPtr,pitchScale){const playbackObjectId=GodotRuntime.parseString(playbackObjectIdStrPtr);"
PITCH_KEPT = PITCH.replace("GodotRuntime.parseString(", "_keptName(")

# A touch starting on the canvas gave it the page's focus; not while the keyboard is up and
# its input has the focus.
# A page back from the background (another app, the tab switched) has no window focus in a
# phone's browser (MIUI Browser, Chromium 135, 2026-12-05), and no input focused then opens
# the keyboard; the window's focus came back only with a touch whose default the page let
# happen (keyboard.html way 9). So a touch starting while the page has no focus is not
# prevented (start and end, AWAY), the browser's mouse events made from it reach nothing of
# the engine (stopped at the window up to its click, their own focus prevented) and its click
# focuses the keyboard's input again that the lifting finger had found shown (SWALLOW).
SWALLOW_MS = 2000
SWALLOW = ('if(!window.cloeverden_swallowing){window.cloeverden_swallowing=true;'
    '["mousedown","mouseup","click"].forEach(function(name){window.addEventListener(name,function(e){'
    '"use strict";if(!window.cloeverden_swallow||Date.now()-window.cloeverden_swallow>%d){return}'
    'e.stopImmediatePropagation();if(name==="mousedown"){e.preventDefault()}if(name!=="click"){return}'
    'window.cloeverden_swallow=0;const elem=window.cloeverden_vk||[GodotDisplayVK.textinput,GodotDisplayVK.textarea]'
    '.find(function(one){return one&&one.style.display==="block"});window.cloeverden_vk=null;'
    'if(elem&&elem.style.display==="block"){elem.blur();'
    'elem.style.display="block";elem.readonly=false;elem.disabled=false;elem.focus()}},true)})}' % SWALLOW_MS)
TOUCH = "function touch_cb(type,evt){if(type===0){GodotConfig.canvas.focus()}"
TOUCH_KEPT = ("function touch_cb(type,evt){" + SWALLOW + "if(type===0){window.cloeverden_away=!document.hasFocus();window.cloeverden_swallow=window.cloeverden_away?Date.now():0}"
    "if(type===0&&!(window.cloeverden_tabs&&window.cloeverden_tabs.up"
    "&&(document.activeElement===GodotDisplayVK.textinput||document.activeElement===GodotDisplayVK.textarea)))"
    "{GodotConfig.canvas.focus()}")
# The keyboard's inputs are not a form to fill in.
VK_INPUT = 'elem.style.outline="none";elem.readonly=true;'
# 16 px text: an iPhone zooms the page into a focused input with smaller text.
VK_INPUT_KEPT = ('elem.style.outline="none";elem.style.fontSize="16px";elem.setAttribute("autocomplete","off");'
    'elem.readonly=true;')
# A phone's browser may open the keyboard only for an input focused inside the touch's own
# handler (an iPhone always, a Xiaomi's MIUI Browser on Chromium 135 too, 2026-12-04), and
# the engine focuses it a frame later, when the field took the press. So the lifting finger
# focuses the keyboard's input again when the field asked for it (shown) and the keyboard is
# not up; where the browser opened the keyboard already, focusing it again changes nothing.
# Only the lift of a touch in which a field asked (`cloeverden_vk_asked`, set by the engine's
# show below, at or after the touch's start, `cloeverden_touch_at`; once). Not a time limit:
# 1.5 s missed a long press, and every tap of a slow runner (frames of 1.7 s). The start is
# noted before the engine hears the touch: it may take the press (and ask) at once. Focusing
# the input at every lift while a field kept it (the keyboard put away with the phone's back)
# took 30-130 ms of each touch's handler in MIUI Browser (the log of 2026-12-05,
# «touchend@touch_cb»), and reopened the keyboard.
TOUCH_END = "func(type,touches.length);if(evt.cancelable){evt.preventDefault()}}"
TOUCH_END_KEPT = ("if(type===0){window.cloeverden_touch_at=performance.now()}func(type,touches.length);"
    "if(type===1&&window.cloeverden_vk_asked&&window.cloeverden_vk_asked>=(window.cloeverden_touch_at||0)"
    "&&!(window.cloeverden_tabs&&window.cloeverden_tabs.up)){window.cloeverden_vk_asked=0;"
    "for(const elem of[GodotDisplayVK.textinput,GodotDisplayVK.textarea]){"
    "if(elem&&elem.style.display===\"block\"){window.cloeverden_vk=elem;if(document.activeElement===elem){elem.blur();"
    "elem.style.display=\"block\";elem.readonly=false;elem.disabled=false}elem.focus()}}}"
    "const away=window.cloeverden_away&&type!==2;if(type===1&&away){window.cloeverden_away=false;"
    "window.cloeverden_swallow=Date.now()}if(evt.cancelable&&!away){evt.preventDefault()}}")
# The engine shows the keyboard twice for a tap on a field, as the field takes the press and
# as the finger lifts, and each time took the focus from its input and gave it back: a frame
# after the lifting finger focused it inside the touch's handler (above), the focus given
# back outside any handler opened no keyboard. An input that has the focus and is shown
# keeps it; only its text, kind and selection change.
VK_SHOW = 'if(GodotDisplayVK.textinput.style.display!==""||GodotDisplayVK.textarea.style.display!==""){GodotDisplayVK.hide()}'
VK_SHOW_KEPT = ('window.cloeverden_vk_asked=performance.now();const kept=document.activeElement;if(!(kept&&kept.style.display==="block"'
    '&&(type===1?kept===GodotDisplayVK.textarea:kept===GodotDisplayVK.textinput))'
    '&&(GodotDisplayVK.textinput.style.display!==""||GodotDisplayVK.textarea.style.display!=="")){GodotDisplayVK.hide()}')
# The engine hears keys only on the canvas, and the keyboard's one-line input changes no
# text at Enter, so the phone keyboard's Enter («→», «Готово», «Отправить») reached nothing:
# the chat was not sent, a field did not pass to the next. The input hands its Enter to the
# canvas as a press and a release at once (the release may never come once the field closes
# at the press); `beforeinput` of a line break is the same key from a keyboard that sends no
# key code for it, heard only when no Enter came just before (strict, no `arguments`).
VK_ENTER = 'GodotDisplayVK.textinput=create("input");'
VK_ENTER_KEPT = (VK_ENTER + '(function(elem){"use strict";let last=0;function send(){last=Date.now();'
    'for(const type of["keydown","keyup"]){GodotConfig.canvas.dispatchEvent(new KeyboardEvent(type,'
    '{key:"Enter",code:"Enter",keyCode:13,bubbles:true,cancelable:true}))}}'
    'GodotEventListeners.add(elem,"keydown",function(evt){if(evt.key==="Enter"||evt.keyCode===13){'
    'evt.preventDefault();if(!evt.repeat){send()}}},false);'
    'GodotEventListeners.add(elem,"beforeinput",function(evt){if(evt.inputType==="insertLineBreak"'
    '||evt.inputType==="insertParagraph"){evt.preventDefault();if(Date.now()-last>500){send()}}},false)'
    '})(GodotDisplayVK.textinput);')


# The canvas losing the page's focus is the engine's window losing its own (WM_WINDOW_FOCUS_OUT),
# and the engine then drops the press it is handing a control (Viewport._drop_mouse_focus). A
# field tapped asks for the keyboard as it takes the focus, inside the press, and the keyboard's
# input taking the page's focus from the canvas so dropped the very press that focused the
# field: the field never heard its first tap (its cross did not clear it, the caret did not go
# where it was tapped), and the press went on unhandled to the world (2026-12-05). The focus
# going to the keyboard's own input is not told: the keyboard is the engine's window still.
CANVAS_BLUR = "GodotEventListeners.add(canvas,evt_name,function(){func(notif[idx])},true)"
CANVAS_BLUR_KEPT = ('GodotEventListeners.add(canvas,evt_name,function(evt){if(evt_name==="blur"&&evt.relatedTarget'
    '&&(evt.relatedTarget===GodotDisplayVK.textinput||evt.relatedTarget===GodotDisplayVK.textarea)){return}'
    'func(notif[idx])},true)')


# Where the engine's memory is set up: the page gets it too (GlWatch reads its size).
WASM = 'wasmMemory=wasmExports["memory"];'
WASM_SHOWN = WASM + 'window.cloeverden_wasm=wasmMemory;'


# A GL fence made and one let go of, whose number the next one takes.
FENCE = "if(sync){var id=GL.getNewId(GL.syncs);sync.name=id;"
FENCE_REUSED = "if(sync){var id=GL.freeSyncs&&GL.freeSyncs.pop()||GL.getNewId(GL.syncs);sync.name=id;"
FENCE_GONE = "GLctx.deleteSync(sync);sync.name=0;GL.syncs[id]=null"
FENCE_KEPT = FENCE_GONE + ";(GL.freeSyncs=GL.freeSyncs||[]).push(id)"

# Where the page decides that an engine ending its frames itself draws into a picture, copied to the canvas after
# (Emscripten's GL.blitOffscreenFramebuffer): the engine draws to the canvas, without a depth buffer of its own.
OWN_PICTURE = ("if(contextAttributes.explicitSwapControl&&!contextAttributes.renderViaOffscreenBackBuffer)"
    "{contextAttributes.renderViaOffscreenBackBuffer=true}")
NO_PICTURE = "contextAttributes.depth=false;"


# `if (index == 0) return;` of RasterizerCanvasGLES3::_render_items in index.wasm (WebAssembly's instructions as bytes),
# with what stands round it, found once in the whole file. The number asked about is dropped instead, and nothing done.
NOTHING_LEFT = bytes.fromhex(
    "2802082203"  # i32.load 8 (index), local.tee 3
    "450d04"  # i32.eqz, br_if 4: return
    "200028 02b0032202 200028 0298032204 49")  # the buffer's number and how many there are, compared
NOTHING_LEFT_DRAWN = NOTHING_LEFT.replace(bytes.fromhex("450d04"), bytes.fromhex("1a0101"))  # drop, nop, nop


# The engine's pass that writes its files to the browser's store: it waits SYNC_WAIT ms
# first (and for a sync of the page's own under way), so the files written meanwhile go too.
SYNC_WAIT = 2000
SYNC = "GodotOS._fs_sync_promise=GodotFS.sync();GodotOS._fs_sync_promise.then(function(err){func()})"
SYNC_LATER = ("GodotOS._fs_sync_promise=new Promise(function(done){\"use strict\";function go(){"
    "if(GodotFS._syncing){setTimeout(go,100);return}GodotFS.sync().then(done)}"
    "setTimeout(go,%d)});GodotOS._fs_sync_promise.then(function(err){func()})" % SYNC_WAIT)


# Where the engine's file system is handed to the page: the page gets a sync of its own.
FS = 'Module["copyToFS"]=GodotFS.copy_to_fs;'
FS_SYNC = FS + (
    'window.cloeverden_fs_sync=function(){"use strict";if(!GodotFS._idbfs){return}IDBFS.cloeverden_keep();'
    'function go(){if(GodotFS._syncing){setTimeout(go,100);return}GodotFS.sync()}go()};')



# The browser's store (Emscripten's IDBFS) is written by comparing every file with every
# entry: a pass stats each file of the persistent folder and reads every key of the store,
# one callback a key, whatever was written. A player's folder holds every world's chunks
# and maps and the mods taken from servers, thousands of files, so each save's pass (every
# 30 s, and after any setting) was hundreds of small tasks before the frames and a heap of
# Dates and paths for the garbage collector: "browser before" 20-100 ms and a full
# collection a minute in a phone's log (2026-11-15). The patch notes the paths the game
# opens for writing, makes, moves or removes in the folder, and a pass writes only those
# (a folder moved, a failed pass or the first pass after loading compare everything).
IDB_MOUNT = "mount:mount=>{var mnt=MEMFS.mount(mount);"
IDB_MOUNT_TRACKED = IDB_MOUNT + "IDBFS.cloeverden_track(mount);"
IDB_SYNC = ("syncfs:(mount,populate,callback)=>{IDBFS.getLocalSet(mount,(err,local)=>{if(err)return callback(err);"
    "IDBFS.getRemoteSet(mount,(err,remote)=>{if(err)return callback(err);var src=populate?remote:local;"
    "var dst=populate?local:remote;IDBFS.reconcile(src,dst,callback)})})},")
IDB_SYNC_DIRTY = (
    # The mounts whose changed paths are noted; FS's calls that change a file wrapped once.
    "cloeverden_mounts:[],"
    "cloeverden_track:mount=>{\"use strict\";mount.cloeverden_dirty=new Set();mount.cloeverden_full=true;"
    "IDBFS.cloeverden_mounts.push(mount);if(FS.cloeverden_wrapped){return}FS.cloeverden_wrapped=true;"
    "function note(path,full){if(typeof path!==\"string\"){return}var ms=IDBFS.cloeverden_mounts;"
    "for(var i=0;i<ms.length;i++){var at=ms[i].mountpoint;if(path.startsWith(at+\"/\")){"
    "if(full){ms[i].cloeverden_full=true}ms[i].cloeverden_dirty.add(path)}}}"
    "var open=FS.open;FS.open=function(path,flags,mode){var stream=open.call(FS,path,flags,mode);"
    "if(typeof flags===\"string\"?flags!==\"r\":(flags&3)!==0){note(stream.path)}return stream};"
    "var write=FS.write;FS.write=function(stream,buffer,offset,length,position,canOwn){"
    "note(stream.path);return write.call(FS,stream,buffer,offset,length,position,canOwn)};"
    "var rename=FS.rename;FS.rename=function(from,to){var dir=false;"
    "try{dir=FS.isDir(FS.stat(from).mode)}catch(e){}note(from,dir);note(to,dir);return rename.call(FS,from,to)};"
    "[\"unlink\",\"rmdir\",\"mkdir\"].forEach(function(name){var f=FS[name];"
    "FS[name]=function(path,mode){note(path);return f.call(FS,path,mode)}});"
    "var symlink=FS.symlink;FS.symlink=function(from,to){note(to);return symlink.call(FS,from,to)}},"
    # What the store does not have yet, the paths of a pass under way too, kept as a draft (web_draft.js).
    "cloeverden_keep:()=>{\"use strict\";var paths=new Set();IDBFS.cloeverden_mounts.forEach(mount=>{"
    "[mount.cloeverden_dirty,mount.cloeverden_going].forEach(some=>{if(some){some.forEach(path=>paths.add(path))}})});"
    "if(window.cloeverden_draft){window.cloeverden_draft.keep(FS,Array.from(paths))}},"
    # What the pages before left in drafts, put into the folder and the store before the game reads it.
    "cloeverden_take:(mount,callback)=>{\"use strict\";if(!window.cloeverden_draft){return callback(null)}"
    "var left=window.cloeverden_draft.take(FS,mount.mountpoint);mount.cloeverden_dirty=new Set();"
    "IDBFS.cloeverden_push(mount,new Set(left.paths),err=>{if(err){left.paths.forEach(path=>mount.cloeverden_dirty.add(path))}"
    "else{window.cloeverden_draft.done(left.names)}callback(null)})},"
    # A pass: its paths are noted till it ends, and again when it failed; the draft it holds all of goes with it.
    "cloeverden_pass:(mount,callback)=>{\"use strict\";var going=mount.cloeverden_going=mount.cloeverden_dirty;"
    "mount.cloeverden_dirty=new Set();var draft=window.cloeverden_draft,kept=draft?draft.kept():0;"
    "return err=>{mount.cloeverden_going=null;if(err){going.forEach(path=>mount.cloeverden_dirty.add(path));"
    "mount.cloeverden_full=true}else if(kept){draft.drop(kept)}callback(err)}},"
    # Writes the noted paths: what is there is put, what is gone is deleted.
    "cloeverden_push:(mount,paths,callback)=>{\"use strict\";if(!paths.size){return callback(null)}"
    "IDBFS.getDB(mount.mountpoint,(err,db)=>{if(err)return callback(err);var errored=false,tr;"
    "try{tr=db.transaction([IDBFS.DB_STORE_NAME],\"readwrite\")}catch(e){return callback(e)}"
    "var store=tr.objectStore(IDBFS.DB_STORE_NAME);function done(err){if(err&&!errored){errored=true;callback(err)}}"
    "tr.onerror=tr.onabort=e=>{done(e.target.error);e.preventDefault()};tr.oncomplete=()=>{if(!errored)callback(null)};"
    "Array.from(paths).sort().forEach(path=>{var there=true;try{FS.stat(path)}catch(e){there=false}"
    "if(there){IDBFS.loadLocalEntry(path,(err,entry)=>{if(err)return done(err);IDBFS.storeRemoteEntry(store,path,entry,done)})}"
    "else{IDBFS.removeRemoteEntry(store,path,done)}})})},"
    "syncfs:(mount,populate,callback)=>{if(mount.cloeverden_dirty&&!populate){"
    "callback=IDBFS.cloeverden_pass(mount,callback);if(!mount.cloeverden_full){"
    "return IDBFS.cloeverden_push(mount,mount.cloeverden_going,callback)}}mount.cloeverden_full=false;"
    "IDBFS.getLocalSet(mount,(err,local)=>{if(err){return callback(err)}"
    "IDBFS.getRemoteSet(mount,(err,remote)=>{if(err){return callback(err)}"
    "var src=populate?remote:local;var dst=populate?local:remote;"
    "IDBFS.reconcile(src,dst,err=>{if(err){mount.cloeverden_full=true}"
    # What loading the store wrote into the folder is in the store already.
    "else if(populate&&mount.cloeverden_dirty){return IDBFS.cloeverden_take(mount,callback)}callback(err)})})})},")


# The page's part in what shader programs the browser builds and when (see above, and the files), before the engine's script.
HEAD = "\t</head>"
# The name of the programs' file that comes with the build is put in once the build was played (first_programs.mjs).
PROGRAMS = "<script>window.cloeverden_first='';</script>\n" + "".join(
    "<script>%s</script>\n" % Path(__file__).with_name(name).read_text() for name in ("web_draft.js", "web_texts.js", "web_programs.js"))

# The engine's own calls where the page puts a program off (web_programs.js, Late): where its uniforms are is not known
# yet, so the engine is given numbers of the page's own, and what it sets of them is kept.
UNIFORM = "var _glGetUniformLocation=(program,name)=>{name=UTF8ToString(name);if(program=GL.programs[program]){"
UNIFORM_LATE = UNIFORM + "if(program.cloeverden_late){return program.cloeverden_late.uniform(name)}"
SET = "var _glUniform1i=(location,v0)=>{"
SET_LATE = SET + "var late=GLctx.currentProgram;if(late&&late.cloeverden_late){late.cloeverden_late.set(location,v0);return}"
SETS = "var _glUniform1iv=(location,count,value)=>{"
SETS_LATE = SETS + ("var late=GLctx.currentProgram;if(late&&late.cloeverden_late){"
    "if(count){late.cloeverden_late.set(location,HEAP32.slice(value>>2,(value>>2)+count))}return}")
# The engine's number of a program it is about to link goes to the one the page built with the same texts, if it did.
LINK = "var _glLinkProgram=program=>{program=GL.programs[program];"
LINK_TWIN = ("var _glLinkProgram=program=>{var id=program;program=GL.programs[id];"
    "var twin=window.cloeverden_ahead&&window.cloeverden_ahead.twin(program);if(twin){twin.name=id;"
    "twin.maxUniformLength=twin.maxAttributeLength=twin.maxUniformBlockNameLength=0;twin.uniformIdCounter=1;"
    "GL.programs[id]=program=twin}")
# The engine's loop goes by a timer while the browser builds programs ahead (web_programs.js, loop).
LOOP = "requestAnimationFrame(func){if(typeof requestAnimationFrame==\"function\"){"
LOOP_AHEAD = ("requestAnimationFrame(func){if(window.cloeverden_ahead&&window.cloeverden_ahead.loop(func)){return}"
    "if(typeof requestAnimationFrame==\"function\"){")

# The page's ask to keep the device's screen on while it is looked at (see above).
AWAKE = """<script>(function(){'use strict';
// Written by tools/web_patch.py: the device's screen stays on while the page is looked at.
var me=window.cloeverden_awake={by:by,line:line,asked:0,why:''};
var lock=null,film=null,wait=0,touched=0;
function seen(){return document.visibilityState==='visible';}
// What keeps the screen on now: the browser's lock, a film, or nothing.
function by(){return lock&&!lock.released?'lock':film&&!film.paused&&film.readyState>2?'film':'';}
function line(){return 'Screen kept on by: '+(by()||'nothing')+(me.why?' ('+me.why+')':'')+', asked '+me.asked;}
function ask(){
if(!document.body||!seen()||wait||by()==='lock'){return;}
me.asked++;
if(!navigator.wakeLock){refused('no Wake Lock');return;}
wait=setTimeout(refused,3000,'no answer');
navigator.wakeLock.request('screen').then(function(got){
clearTimeout(wait);wait=0;me.why='';lock=got;
if(film){film.pause();film.srcObject=null;film.remove();film=null;}
// Let go of while the page is looked at too, as Firefox does on a low battery.
got.addEventListener('release',function(){setTimeout(ask,1000);});
},function(e){refused(e.name+': '+e.message);});}
function refused(why){
clearTimeout(wait);wait=0;
if(!seen()||by()==='lock'){return;}
me.why=why;
if(!film){
var c=document.createElement('canvas'),g=c.getContext('2d');
c.width=c.height=16;
film=document.createElement('video');
film.muted=film.playsInline=true;
film.srcObject=c.captureStream(1);
g.fillRect(0,0,16,16);
film.style.cssText='position:fixed;left:0;top:0;width:100%;height:100%;opacity:0;pointer-events:none;z-index:-1';
document.body.appendChild(film);}
film.play().catch(function(e){me.why+='; film: '+e.name;});}
document.addEventListener('DOMContentLoaded',ask);
document.addEventListener('visibilitychange',function(){if(seen()){ask();}else if(film){film.pause();}});
// A browser that never gives the lock is asked by touches every 5 s at most.
['touchend','mouseup','keydown'].forEach(function(name){window.addEventListener(name,function(){
if(by()!=='lock'&&Date.now()-touched>5000){touched=Date.now();ask();}},{capture:true,passive:true});});
})();</script>
"""

def patch(path: Path, old: str | bytes, new: str | bytes, what: str, count: int = 1) -> None:
    code = isinstance(old, bytes)
    text = path.read_bytes() if code else path.read_text()
    if new in text:
        print("%s: patched already" % path)
        return
    if text.count(old) != count:
        sys.exit("%s: not the file tools/web_patch.py knows; look at it again" % path)
    text = text.replace(old, new)
    path.write_bytes(text) if code else path.write_text(text)
    print("%s: %s" % (path, what))


def main() -> None:
    out = Path(sys.argv[1] if len(sys.argv) > 1 else "build/web")
    patch(out / "index.audio.position.worklet.js", OLD, NEW, "a position report every %d frames" % REPORT)
    patch(out / "index.audio.worklet.js", MIX_READ, MIX_READ_HALF, "the engine's mix asked for half a buffer at a time")
    patch(out / "index.js", MIX_SENT, MIX_HANDED, "the engine's mix sent without the rest of its buffer")
    patch(out / "index.js", COPY, SHARED, "a sample's buffer shared by its source nodes, not copied at every play")
    patch(out / "index.js", SOURCE, LOOPED, "looping sounds loop in Web Audio", 2)
    patch(out / "index.js", BUS_IN, BUS_ECHO, "the buses of caves echo")
    patch(out / "index.js", CLOCK, CLOCK_HALVES, "the time written without a BigInt")
    patch(out / "index.js", FEATURE, FEATURE_KEPT, "the names of the browser's features kept, not read into a string each call")
    patch(out / "index.js", VOLUMES, VOLUMES_KEPT, "the names of the voices whose volumes change kept")
    patch(out / "index.js", PITCH, PITCH_KEPT, "the names of the voices whose pitch changes kept")
    patch(out / "index.js", TOUCH, TOUCH_KEPT, "a touch leaves the page's focus with the keyboard's input while it is up")
    patch(out / "index.js", VK_INPUT, VK_INPUT_KEPT, "the keyboard's inputs are not filled in by the browser, nor zoomed into")
    patch(out / "index.js", TOUCH_END, TOUCH_END_KEPT, "a phone's keyboard opens as the finger lifts off a field")
    patch(out / "index.js", VK_SHOW, VK_SHOW_KEPT, "the keyboard's input keeps the focus when the field asks for the keyboard again")
    patch(out / "index.js", VK_ENTER, VK_ENTER_KEPT, "the phone keyboard's Enter reaches the field")
    patch(out / "index.js", CANVAS_BLUR, CANVAS_BLUR_KEPT, "a field hears the tap that opens the keyboard")
    patch(out / "index.js", FS, FS_SYNC, "the page can write the files to the browser's store at once")
    patch(out / "index.js", IDB_MOUNT, IDB_MOUNT_TRACKED, "the paths the game changes in the persistent folder noted")
    patch(out / "index.js", IDB_SYNC, IDB_SYNC_DIRTY, "a pass to the browser's store writes only the paths changed")
    patch(out / "index.html", HEAD, PROGRAMS + ECHO + AWAKE + HEAD, "the echo of caves, files not saved yet kept as the page goes, which shader programs the browser builds and when, the page keeps the screen on")
    patch(out / "index.js", UNIFORM, UNIFORM_LATE, "the uniforms of a program put off numbered by the page")
    patch(out / "index.js", SET, SET_LATE, "a value set of a program put off kept")
    patch(out / "index.js", SETS, SETS_LATE, "values set of a program put off kept")
    patch(out / "index.js", LINK, LINK_TWIN, "a program the page built with the same texts is the engine's")
    patch(out / "index.js", LOOP, LOOP_AHEAD, "the engine's loop by a timer while programs are built ahead")
    patch(out / "index.js", WASM, WASM_SHOWN, "the engine's memory shown to the page")
    patch(out / "index.js", FENCE, FENCE_REUSED, "a GL fence takes the number of one gone")
    patch(out / "index.js", FENCE_GONE, FENCE_KEPT, "a GL fence gone leaves its number")
    patch(out / "index.js", OWN_PICTURE, NO_PICTURE, "a frame drawn to the canvas itself, without a copy or a wait")
    patch(out / "index.wasm", NOTHING_LEFT, NOTHING_LEFT_DRAWN, "a canvas that fills its buffer to the last place is drawn")
    patch(out / "index.js", SYNC, SYNC_LATER, "the files go to the browser's store %d ms after the first written" % SYNC_WAIT)


if __name__ == "__main__":
    main()
