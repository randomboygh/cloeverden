// The echo of caves in the browser (put into the page by tools/web_patch.py with the effects of default_bus_layout.tres).
// The page plays the game's sounds itself, past the engine's effects, so the same echo is made of the browser's nodes:
// AudioEffectDelay's feedback is a delay fed back through a dull filter, AudioEffectReverb a convolver whose answer to a
// click is worked out as the engine does it (reverb_filter.cpp). One channel: two cost twice as much. The dry sound goes
// its own way. Made when the first sound goes through the bus.
(function () {
  'use strict';
  // Freeverb's tunings, in seconds.
  var COMBS = [0.025306122448979593, 0.026938775510204082, 0.028956916099773241, 0.03074829931972789, 0.032244897959183672,
    0.03380952380952381, 0.035306122448979592, 0.036666666666666667];
  var PASSES = [0.0051020408163265302, 0.007732426303854875, 0.01, 0.012607709750566893];
  // The rumble is cut where it is this quiet beside all of it (of its energy), or here at the latest, in seconds.
  var LEFT = 1e-5;
  var LONGEST = 1.0;

  function linear(db) { return Math.pow(10, db / 20); }

  // What the reverb `r` answers to a click, without the click.
  function answer(r, rate) {
    var n = Math.round(LONGEST * rate), src = new Float32Array(n), out = new Float32Array(n), i, k, line, was, size;
    var pre = Math.max(10, Math.round(r.predelay_msec / 1000 * rate));
    for (i = 0; i < n; i++) { src[i] = (i ? 0 : 1) + (i >= pre ? src[i - pre] * r.predelay_feedback : 0); }
    if (r.hipass > 0) {
      var a = Math.exp(-2 * Math.PI * r.hipass * 6000 / rate), b = (1 + a) / 2, before = 0, last = 0;
      for (i = 0; i < n; i++) { was = src[i]; last = was * b - before * b + last * a; before = was; src[i] = last; }
    }
    var back = 0.7 + r.room_size * 0.28, damp = Math.pow(r.damping / 2 + 0.5, 2);
    damp = Math.exp(-2 * Math.PI * damp * 10000 / rate);
    COMBS.forEach(function (tuning) {
      size = Math.round(tuning * rate); line = new Float32Array(size);
      var held = 0;
      for (i = 0, k = 0; i < n; i++) {
        held = line[k] * back * (1 - damp) + held * damp;
        line[k] = src[i] + held; out[i] += held;
        if (++k >= size) { k = 0; }
      }
    });
    PASSES.forEach(function (tuning) {
      size = Math.round(tuning * rate); line = new Float32Array(size);
      for (i = 0, k = 0; i < n; i++) {
        was = line[k]; line[k] = 0.7 * was + out[i]; out[i] = was - 0.7 * line[k];
        if (++k >= size) { k = 0; }
      }
    });
    var all = 0, left = 0, end = n;
    for (i = 0; i < n; i++) { out[i] *= r.wet * 0.6; all += out[i] * out[i]; }
    while (end > 1 && left < all * LEFT) { end--; left += out[end] * out[end]; }
    return out.subarray(0, end);
  }

  var me = window.cloeverden_echo = {
    // The effects of each bus with an echo, by its number, as named in default_bus_layout.tres.
    buses: {},
    // How many buses were given their echo (tests/browser_smoke.mjs).
    made: 0,
    // Sets the echo of bus `id`, if it has one, between its nodes `from` and `to`, beside the way between them.
    join: function (ctx, id, from, to) {
      var fx = me.buses[id];
      if (!fx) { return; }
      function gain(value, channels) {
        var node = ctx.createGain();
        node.gain.value = value; node.channelCount = channels; node.channelCountMode = 'explicit';
        return node;
      }
      // The engine's six channels are made two first, as the speakers hear them, else the one would be louder.
      var last = gain(1, 1);
      from.connect(gain(1, 2)).connect(last);
      var d = fx.delay, r = fx.reverb;
      if (d && d.feedback_active) {
        var c = Math.exp(-2 * Math.PI * d.feedback_lowpass / ctx.sampleRate);
        var line = ctx.createDelay(2), back = gain(linear(d.feedback_level_db), 1);
        line.delayTime.value = d.feedback_delay_ms / 1000;
        last.connect(line).connect(new IIRFilterNode(ctx, { feedforward: [1 - c], feedback: [1, -c] })).connect(back);
        back.connect(last); back.connect(to);
      }
      if (r) {
        var heard = answer(r, ctx.sampleRate), buffer = ctx.createBuffer(1, heard.length, ctx.sampleRate);
        buffer.copyToChannel(heard, 0);
        var rumble = ctx.createConvolver();
        rumble.normalize = false; rumble.buffer = buffer;
        last.connect(rumble).connect(to);
      }
      me.made++;
    },
  };
})();
