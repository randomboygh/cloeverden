#!/bin/bash
# The film's copy of the tree brought up to the working one, with its patches: the frame clock, the sounds logged, no freeze card.
cd /home/user/cloeverden && tar -cf - src content tools shaders assets scenes lang 2>/dev/null | tar -xf - -C /tmp/w/film
cd /tmp/w/film
grep -rl "Time.get_ticks_msec()" src | xargs sed -i 's/Time\.get_ticks_msec()/(100000 + Engine.get_process_frames() * 1000 \/ 30)/g'
python3 -I - <<'PY'
p = "/tmp/w/film/src/client/audio/sound_base.gd"
s = open(p, encoding="utf-8").read()
old = "	var p_scale := pitch * randf_range(0.94, 1.06)\n"
assert s.count(old) == 1
s = s.replace(old, old + """	var off := Vector3.ZERO if pos == Vector3.INF or _listener == null else pos - _listener.global_position
	print("SOUND %d %s %d %.2f %.3f %.2f %.2f %s" % [Engine.get_process_frames(), id, variant, db, p_scale, off.length(), off.x, bus])
""")
open(p, "w", encoding="utf-8").write(s)
p = "/tmp/w/film/src/client/ui/hud_menus.gd"
s = open(p, encoding="utf-8").read()
old = "func offer_report(seconds: int) -> void:\n"
assert s.count(old) == 1
s = s.replace(old, old + "	return\n")
open(p, "w", encoding="utf-8").write(s)
PY
