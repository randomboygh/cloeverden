extends RefCounted
## What the browser did since the last look, for the freezes' log (PerfPanel): the
## shader programs its WebGL built and the time that took (the first draw of a thing
## under lights it was not drawn under before, or of a new kind of thing; which, by
## the shader's own uniforms and the defines of the variant, once the warm-up is
## over), the data sent to the GPU (meshes, instances, textures) and the time that
## took, the page's full garbage collections (with the heap before and after, where the
## page tells it), when the engine's frame callback began and when the last one ended (so
## the time outside the engine's own work splits into before the frame, between the
## callbacks and after the drawing), whether the page's thread was busy or waited for the
## browser where the next callback was long in coming, and how long the GPU's process took
## to answer it then, and the long frames
## the page saw with what ran in them (the game's frame, touch events, the sound's
## messages, the rendering), from the browser's long-animation-frame entries. It wraps
## those calls of WebGL2 and requestAnimationFrame in the page with a clock and watches
## an object no one holds that a collection takes away; off the web it sees nothing.

const SCRIPT := """
(function () {
	'use strict';
	if (window.cloeverden_gl || typeof WebGL2RenderingContext === 'undefined') return;
	var s = window.cloeverden_gl = {};
	var programs = 0, build_ms = 0, sent = 0, send_ms = 0;
	// The engine's context, once it built a shader (to ask what it supports).
	var ctx = null, parallel = -1;
	var started = false, late = [];
	var collections = 0;
	var frames = [];
	var cb_start = 0, cb_end = 0;
	// The wait for the next callback (see beat): its timer and when it was set, the ms the timer came late by, the
	// fence asked for and when it was told passed (ms after the callback ended, 0 while it is not), and what the last
	// long wait came to: [ms between the callbacks, of them busy, the fence's].
	var BEAT = 25;
	var timer = 0, beaten = 0, held = 0, fence = null, passed = 0, gap = [0, 0, 0];
	var gc_at = 0, heap_peak = 0, heap_after = 0, reported = 0, takes = 0;
	var p = WebGL2RenderingContext.prototype;
	// Bytes a call sends, as the engine calls them (data from the WASM heap with an
	// offset and a length); textures as four bytes a texel.
	var sizes = {
		bufferData: function (n, a, b, c, d, e) {
			return typeof b === 'number' ? b : n >= 5 ? e : b ? b.byteLength : 0;
		},
		bufferSubData: function (n, a, b, c, d, e) { return n >= 5 ? e : c ? c.byteLength : 0; },
		texImage2D: function (n, a, b, c, d, e) { return n >= 9 ? d * e * 4 : 0; },
		texSubImage2D: function (n, a, b, c, d, e, f) { return n >= 9 ? e * f * 4 : 0; },
		texImage3D: function (n, a, b, c, d, e, f) { return d * e * f * 4; },
		texSubImage3D: function (n, a, b, c, d, e, f, g, h) { return f * g * h * 4; },
	};
	// Calls f on self with the first n arguments: WebGL picks what a call does by how
	// many it gets, and handing `arguments` on would make an object for the garbage
	// collector at every call (texSubImage3D takes the most, 12).
	function call(f, self, n, a, b, c, d, e, g, h, i, j, k, l, m) {
		switch (n) {
			case 0: return f.call(self);
			case 1: return f.call(self, a);
			case 2: return f.call(self, a, b);
			case 3: return f.call(self, a, b, c);
			case 4: return f.call(self, a, b, c, d);
			case 5: return f.call(self, a, b, c, d, e);
			case 6: return f.call(self, a, b, c, d, e, g);
			case 7: return f.call(self, a, b, c, d, e, g, h);
			case 8: return f.call(self, a, b, c, d, e, g, h, i);
			case 9: return f.call(self, a, b, c, d, e, g, h, i, j);
			case 10: return f.call(self, a, b, c, d, e, g, h, i, j, k);
			case 11: return f.call(self, a, b, c, d, e, g, h, i, j, k, l);
		}
		return f.call(self, a, b, c, d, e, g, h, i, j, k, l, m);
	}
	// What a program linked after the warm-up is: the kind of shader (by the data
	// block it reads), the uniforms the game's own shader declared (the engine prefixes
	// them with m_ and keeps them in a block, where a global uniform, which every shader
	// has dozens of, is a uint, its place among them), else its other names (varyings and
	// functions), and the defines
	// of the variant that tell what it is drawn for (the shadow pass, many instances,
	// which lights are off, the mesh's attributes), without the ones every program has.
	var DROP = /^(APPLY_TONEMAPPING|MATERIAL_UNIFORMS_USED|VERTEX_CODE_USED|FRAGMENT_CODE_USED|LIGHT_CODE_USED|VERTEX_WORLD_COORDS_USED|DISABLE_REFLECTION_PROBE|DISABLE_LIGHTMAP|SPECULAR_SCHLICK_GGX|SHADOW_MODE_PCF_5|NORMAL_USED|UV_USED)$/;
	function describe(gl, prog) {
		var shaders = gl.getAttachedShaders(prog) || [];
		var defs = [], names = [], others = [];
		var kind = '';
		for (var q = 0; q < shaders.length; q++) {
			var src = gl.getShaderSource(shaders[q]) || '';
			if (!kind) {
				kind = src.indexOf('SceneData') >= 0 ? 'scene' : src.indexOf('CanvasData') >= 0 ? 'canvas'
					: src.indexOf('FrameData') >= 0 ? 'particles' : 'other';
			}
			var re = /^#define ([A-Z][A-Z0-9_]*)\\s*$/gm, m;
			var head = src.slice(0, 4000);
			while ((m = re.exec(head)) !== null) if (!DROP.test(m[1]) && defs.indexOf(m[1]) < 0) defs.push(m[1]);
			var block = /uniform MaterialUniforms\\s*\\{([^}]*)\\}/.exec(src);
			var shared = {}, one = /(\\w+)\\s+m_([A-Za-z0-9_]+)/g;
			while (block && (m = one.exec(block[1])) !== null) {
				if (m[1] === 'uint') shared[m[2]] = true;
				else if (names.length < 6 && names.indexOf(m[2]) < 0) names.push(m[2]);
			}
			if (names.length) continue;
			var rn = /(sampler\\w+\\s+)?\\bm_([A-Za-z0-9_]+)/g;
			while ((m = rn.exec(src)) !== null && others.length < 6) {
				if (m[1]) shared[m[2]] = true;
				if (!(m[2] in shared) && others.indexOf(m[2]) < 0) others.push(m[2]);
			}
		}
		if (!names.length) names = others;
		return kind + (names.length ? ' ' + names.join(',') : '') + (defs.length ? ' ' + defs.join(' ') : '');
	}
	function wrap(name, build) {
		var f = p[name];
		if (typeof f !== 'function') return;
		var size = sizes[name];
		var link = name === 'linkProgram';
		p[name] = function (a, b, c, d, e, g, h, i, j, k, l, m) {
			// How many it was called with, without `arguments` (an object at every call):
			// WebGL treats arguments left undefined at the end as not given.
			var n = m !== undefined ? 12 : l !== undefined ? 11 : k !== undefined ? 10 : j !== undefined ? 9
				: i !== undefined ? 8 : h !== undefined ? 7 : g !== undefined ? 6 : e !== undefined ? 5
				: d !== undefined ? 4 : c !== undefined ? 3 : b !== undefined ? 2 : a !== undefined ? 1 : 0;
			var t = performance.now();
			var r = call(f, this, n, a, b, c, d, e, g, h, i, j, k, l, m);
			t = performance.now() - t;
			if (build) {
				ctx = this;
				build_ms += t;
				// One the page had built before the engine asked for it (tools/web_programs.js) is not built now.
				if (link && !a.cloeverden_twin) {
					programs++;
					if (started && late.length < 8) late.push(describe(this, a));
				}
			} else {
				send_ms += t;
				sent += size(n, a, b, c, d, e, g, h, i, j, k, l, m);
			}
			return r;
		};
	}
	// Building waits on the GPU's process at the status asked after compiling and linking.
	['compileShader', 'linkProgram', 'getShaderParameter', 'getProgramParameter'].forEach(function (n) { wrap(n, true); });
	['bufferData', 'bufferSubData', 'texImage2D', 'texSubImage2D', 'texImage3D', 'texSubImage3D'].forEach(function (n) { wrap(n, false); });
	// The engine runs its frame in the page's animation frame callback: when the one
	// under way began and when the last one ended.
	var raf = window.requestAnimationFrame;
	if (typeof raf === 'function') {
		window.requestAnimationFrame = function (cb) {
			return raf.call(window, function (ts) {
				cb_start = performance.now();
				waited();
				cb(ts);
				cb_end = beaten = performance.now();
				held = passed = 0;
				clearTimeout(timer);
				timer = setTimeout(beat, BEAT);
			});
		};
	}
	// While the next callback is long in coming a timer goes every BEAT ms: a thread at work keeps it waiting, one that
	// waits for the browser to ask for a frame does not. In an ordinary frame the next callback is there before the
	// first beat, and nothing but the timer is set. From the first beat on it asks when the GPU's process is done with
	// all that was sent to it. After two seconds (the page hidden) it lets the wait be.
	function beat() {
		var now = performance.now();
		held += Math.max(now - beaten - BEAT, 0);
		beaten = now;
		if (ctx && !passed) {
			if (!fence) {
				fence = ctx.fenceSync(ctx.SYNC_GPU_COMMANDS_COMPLETE, 0);
				ctx.flush();
			} else if (answered()) passed = now - cb_end;
		}
		if (now - cb_end < 2000) timer = setTimeout(beat, BEAT);
	}
	function answered() {
		return ctx.getSyncParameter(fence, ctx.SYNC_STATUS) === ctx.SIGNALED;
	}
	// The next callback is there: what the wait for it came to.
	function waited() {
		clearTimeout(timer);
		var ms = cb_start - cb_end;
		if (!cb_end || ms <= BEAT) return;
		held += Math.max(cb_start - beaten - BEAT, 0);
		if (fence && !passed && answered()) passed = ms;
		gap = [ms, held, fence ? passed || -1 : 0];
		if (fence) ctx.deleteSync(fence);
		fence = null;
	}
	// The page's heap in use (Chrome tells it; 0 elsewhere). Asking makes a small
	// object, so it is asked seldom.
	function heap() {
		var m = performance.memory;
		return m ? m.usedJSHeapSize : 0;
	}
	// Garbage collections, counted by an object no one holds that one takes away, put
	// back at once. A finalizer tells, unlike WeakRef.deref, which would keep the object
	// alive through the frame it is asked in; it runs after the full collections alone
	// (the young ones keep what a finalizer watches), in a task of its own, which can
	// come frames after the pause the collection made.
	if (typeof FinalizationRegistry !== 'undefined') {
		var gone = new FinalizationRegistry(function () {
			collections++;
			gc_at = performance.now();
			heap_after = heap();
			gone.register({}, 0);
		});
		gone.register({}, 0);
	}
	// The page's long frames (over 50 ms), each with when it began, how long it was and
	// what ran in it for 5 ms or more: the scripts by what called them and which
	// function of the page that was ("touchend@touch_cb"), the style and layout they made
	// the browser work out at once, and the time before the first script and after the
	// last one that no script took (the page's own tasks, a garbage collection of its own,
	// waiting for the GPU), as "start:ms:name ms,name ms".
	if (typeof PerformanceObserver !== 'undefined') {
		try {
			new PerformanceObserver(function (list) {
				var es = list.getEntries();
				for (var q = 0; q < es.length; q++) {
					var e = es[q];
					var by = {}, order = [], sc = e.scripts || [], layout = 0;
					var first = e.startTime + e.duration, last = e.startTime;
					for (var r = 0; r < sc.length; r++) {
						first = Math.min(first, sc[r].startTime);
						last = Math.max(last, sc[r].startTime + sc[r].duration);
						var inv = String(sc[r].invoker || sc[r].invokerType || '');
						if (inv.indexOf('requestAnimationFrame') >= 0 || inv.indexOf('FrameRequestCallback') >= 0) inv = 'frame';
						else {
							var dot = inv.lastIndexOf('.');
							inv = dot >= 0 ? inv.slice(dot + 1) : inv;
							if (inv.indexOf('on') === 0) inv = inv.slice(2);
							if (inv === 'message' || inv === 'ended') inv = 'sound';
						}
						// Which function of the page ran (the engine's own are named in its
						// index.js), and the style and layout it made the browser work out at once.
						var fn = String(sc[r].sourceFunctionName || '').replace(/[|;,:@ ]/g, '').slice(0, 24);
						if (fn) inv += '@' + fn;
						if (!(inv in by)) { by[inv] = 0; order.push(inv); }
						by[inv] += sc[r].duration;
						layout += sc[r].forcedStyleAndLayoutDuration || 0;
					}
					var parts = [];
					var pre = first - e.startTime, post = e.startTime + e.duration - last;
					if (pre >= 5) parts.push('before ' + Math.round(pre));
					for (r = 0; r < order.length; r++) if (by[order[r]] >= 5) parts.push(order[r] + ' ' + Math.round(by[order[r]]));
					if (layout >= 5) parts.push('layout ' + Math.round(layout));
					if (post >= 5) parts.push('after ' + Math.round(post));
					if (frames.length < 16) frames.push(Math.round(e.startTime) + ':' + Math.round(e.duration) + ':' + parts.join(','));
				}
			}).observe({type: 'long-animation-frame', buffered: false});
		} catch (err) {}
	}
	s.started = function () { started = true; };
	// The programs built and the ms spent in the calls so far, and whether the browser could
	// build them in the background (KHR_parallel_shader_compile, which the engine does not
	// use), and the programs given a stub and stubs drawn (tools/web_patch.py STUBS):
	// "programs,ms,1|0,stubs,drawn" (ShaderWarmup).
	s.totals = function () {
		if (parallel < 0 && ctx) {
			var ext = ctx.getSupportedExtensions() || [];
			parallel = ext.indexOf('KHR_parallel_shader_compile') >= 0 ? 1 : 0;
		}
		var stubs = window.cloeverden_stubs || {programs: 0, drawn: 0};
		return programs + ',' + build_ms.toFixed(1) + ',' + Math.max(parallel, 0) + ',' + stubs.programs + ',' + stubs.drawn;
	};
	// The page's heap in use and held, and the engine's memory (the WebAssembly memory, which
	// only grows; tools/web_patch.py hands it to the page), bytes: "used,held,engine".
	s.memory = function () {
		var m = performance.memory, w = window.cloeverden_wasm;
		return (m ? m.usedJSHeapSize : 0) + ',' + (m ? m.totalJSHeapSize : 0) + ',' + (w ? w.buffer.byteLength : 0);
	};
	// Everything since the last call, as one string (one call a frame, little garbage):
	// "programs,build ms,bytes sent,send ms,collections,now,callback began,last
	// callback ended,last collection told at,heap peak before it,heap after it,long wait
	// between the callbacks,of it busy,the GPU's answer|long
	// frames;...|late programs;...". The counts are totals; the wait, the frames and programs are
	// handed over once; the heap's peak is of the time since the collection before.
	s.take = function () {
		if ((++takes & 15) === 0) heap_peak = Math.max(heap_peak, heap());
		var out = programs + ',' + build_ms.toFixed(1) + ',' + sent + ',' + send_ms.toFixed(1) + ',' + collections + ','
			+ performance.now().toFixed(1) + ',' + cb_start.toFixed(1) + ',' + cb_end.toFixed(1) + ','
			+ gc_at.toFixed(1) + ',' + heap_peak + ',' + heap_after + ',' + gap[0].toFixed(1) + ',' + gap[1].toFixed(1) + ','
			+ gap[2].toFixed(1) + '|' + frames.join(';') + '|' + late.join(';');
		if (gap[0]) gap = [0, 0, 0];
		frames.length = 0;
		late.length = 0;
		if (collections !== reported) {
			reported = collections;
			heap_peak = heap_after;
		}
		return out;
	};
})();
"""

## The page's counters (a JavaScriptObject), null off the web.
var _js = null
## The counters at the last look: programs, ms building, bytes sent, ms sending,
## collections.
var _last := PackedFloat64Array([0.0, 0.0, 0.0, 0.0, 0.0])


func _init() -> void:
	if not OS.has_feature("web"):
		return
	# `?nogl` in the page's address leaves the calls unwrapped, to measure what the
	# watch costs on a phone (audit UI-106); the freezes' log then tells less.
	# The page answers a JS boolean as the number 0 or 1, and `0 == true` was a runtime error that
	# ended this before the script went in: the watch was off in every browser (2026-12-04).
	if str(JavaScriptBridge.eval("window.location.search.indexOf('nogl') >= 0 ? 'off' : 'on'", true)) == "off":
		return
	JavaScriptBridge.eval(SCRIPT, true)
	_js = JavaScriptBridge.get_interface("cloeverden_gl")


## The warm-up is over: programs linked from now on are described (see take).
func started() -> void:
	if _js != null:
		_js.started()


## The page's heap in use and held and the engine's memory, MB (0 where the page does not
## tell: the heap only in Chrome's kin), or [] off the web.
func memory() -> PackedFloat64Array:
	if _js == null:
		return PackedFloat64Array()
	var nums := str(_js.memory()).split_floats(",")
	if nums.size() < 3:
		return PackedFloat64Array()
	return PackedFloat64Array([nums[0] / 1048576.0, nums[1] / 1048576.0, nums[2] / 1048576.0])


## What happened since the last call, or {} off the web: "programs" built and
## "build_ms", "sent" KB and "send_ms", "collections" of garbage, "now" (the page's
## clock, ms), "callback" (when the frame callback under way began on it) and
## "callback_end" (when the last one ended), "gc_at" (when the last collection was told,
## on it), "heap_peak" and "heap_after" (MB the page's heap held at most before that
## collection and right after it; 0 where the page does not tell), "wait": a long wait
## from the end of the callback before to this one, ms (0: not long), "wait_busy": of it
## the ms the page's thread was at work, "wait_gpu": how long after that callback the GPU's
## process was done with what it was sent (0: not asked, -1: not yet), "frames": the page's
## long frames since, each [start on the page's clock, ms, what ran], and "late": the
## programs built after the warm-up, described.
func take() -> Dictionary:
	if _js == null:
		return {}
	var text: String = str(_js.take())
	var sections := text.split("|")
	var nums := sections[0].split_floats(",")
	if nums.size() < 14:
		return {}
	var out := {
		"programs": nums[0] - _last[0], "build_ms": nums[1] - _last[1], "sent": (nums[2] - _last[2]) / 1024.0,
		"send_ms": nums[3] - _last[3], "collections": int(nums[4] - _last[4]),
		"now": nums[5], "callback": nums[6], "callback_end": nums[7], "gc_at": nums[8],
		"heap_peak": nums[9] / 1048576.0, "heap_after": nums[10] / 1048576.0,
		"wait": nums[11], "wait_busy": nums[12], "wait_gpu": nums[13], "frames": [], "late": [],
	}
	for i in 5:
		_last[i] = nums[i]
	if sections.size() > 1 and sections[1] != "":
		for f in sections[1].split(";"):
			var bits := f.split(":", true, 2)
			if bits.size() == 3:
				out.frames.append([float(bits[0]), float(bits[1]), bits[2]])
	if sections.size() > 2 and sections[2] != "":
		out.late = Array(sections[2].split(";"))
	return out


## Asks the browser whether it draws without the graphics card (a fresh WebGL2 context
## with failIfMajorPerformanceCaveat is refused, or the renderer is a software one:
## SwiftShader, WARP's «Basic Render Driver», llvmpipe), and its renderer's name.
const GPU_SCRIPT := """
(function () {
	'use strict';
	try {
		var c = document.createElement('canvas');
		var fast = c.getContext('webgl2', {failIfMajorPerformanceCaveat: true});
		var gl = fast || document.createElement('canvas').getContext('webgl2');
		var name = '';
		if (gl) {
			var e = gl.getExtension('WEBGL_debug_renderer_info');
			name = String(e ? gl.getParameter(e.UNMASKED_RENDERER_WEBGL) : gl.getParameter(gl.RENDERER));
			var lose = gl.getExtension('WEBGL_lose_context');
			if (lose) lose.loseContext();
		}
		var slow = !fast || /swiftshader|llvmpipe|basic render|software|warp/i.test(name);
		return (slow ? '1' : '0') + name;
	} catch (x) {
		return '0';
	}
})()
"""
## The answer, asked once: [drawn without the graphics card, the renderer's name].
static var _gpu: Array = []


## Whether the browser draws the game without the graphics card (hardware acceleration
## off in its settings, or the card blocked): then even a strong computer gets a few
## frames a second (decision 186: Edge at 5 FPS). Always false off the web.
static func software() -> bool:
	return _gpu_answer()[0]


## The name of what the browser draws with, as it tells it; "" off the web.
static func renderer() -> String:
	return _gpu_answer()[1]


static func _gpu_answer() -> Array:
	if _gpu.is_empty():
		_gpu = [false, ""]
		if OS.has_feature("web"):
			var text := str(JavaScriptBridge.eval(GPU_SCRIPT, true))
			_gpu = [text.begins_with("1"), text.substr(1)]
	return _gpu
