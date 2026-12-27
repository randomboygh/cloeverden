extends "res://tests/unit/test_case.gd"
## The character's sprite sheet: its layers, looks and dyes, eating, reach and gestures.

const Looks := preload("res://src/shared/content/looks.gd")
const PlayerScript := preload("res://src/client/view/player.gd")
const SpriteSheet := preload("res://src/client/view/sprite_sheet.gd")
const Figure := preload("res://src/client/view/figure.gd")
const FigurePreview := preload("res://src/client/ui/character/figure_preview.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const Gestures := preload("res://src/shared/game/gestures.gd")
## Adds to `found` the colours of `keys` that `img` has in its first COLOURS_SEEN
## pixels across (the stand, the walk: every part of the figure shows there; the whole
## of a sheet is too slow to read here).
const COLOURS_SEEN := 160


func run() -> void:
	_test_sprite_sheet()
	_test_preview_ring()
	_test_eat()
	_test_reach()
	_test_gestures()
	_test_thought()


## What the parts of _test_sprite_sheet() share, set as they run.
var look: Array
var s: SpriteSheet
var cols: int
var fw: int
var fh: int
var img: Image
var sleep: Vector3i
var lain: Rect2i
var standing: Rect2i
var dark: Color
var anchors: Array
var works: Dictionary
var chop: Array
var axe: Dictionary
var cell: Vector2i
var with_axe: Image
var trail: Image
var bow: Dictionary
var p


func _test_sprite_sheet() -> void:
	_test_sprite_sheet_layers()
	_test_sprite_sheet_pictures_kept()
	_test_sprite_sheet_standing_only()
	_test_sprite_sheet_deaths()
	_test_sprite_sheet_soles()
	_test_sprite_sheet_clothes()
	_test_sprite_sheet_hands()
	_test_sprite_sheet_rowing()
	_test_sprite_sheet_held()
	_test_sprite_sheet_thrown()
	_test_sprite_sheet_icon_and_light()
	_test_sprite_sheet_blade_trail()
	_test_sprite_sheet_scythe()
	_test_sprite_sheet_bow()
	_test_sprite_sheet_edges()
	_test_sprite_sheet_work_once()
	_test_sprite_sheet_walk_pace()
	# The parts' state let go, as a local would be (lambdas on signals hold this file).
	s = null
	img = null
	with_axe = null
	trail = null
	p = null


func _test_sprite_sheet_layers() -> void:
	_check(SpriteSheet.direction_of(Vector2(0, 1)) == "s", "pushing south faces south")
	_check(SpriteSheet.direction_of(Vector2(1, 0)) == "e", "pushing east faces east")
	_check(SpriteSheet.direction_of(Vector2(-1, -1)) == "nw", "pushing north-west faces north-west")
	_check(SpriteSheet.direction_of(Vector2(0.3, -1)) == "n", "a push mostly north faces north")
	look = ["body", "hair", "shirt", "trousers", "boots"]
	s = Figure.sheet(look, {}, true)
	cols = s.columns
	fw = s.frame_size.x
	fh = s.frame_size.y
	_check(cols == 94 and fw == 32 and fh == 32, "player sheet: standing, six of walking, jumping, swimming, seven works of four, asleep, sitting, rowing, twelve of gestures, eight of paddling, six of playing, twelve of the deaths' falls, eight more of playing; 32 by 32 frames")
	_check(s.texture.get_width() == cols * fw and s.texture.get_height() == 8 * fh, "player sheet has eight directions")
	img = s.texture.get_image()


## Of the layers' pictures, 4 MB each, their cells are kept, squeezed (Figure._cell), and the sheet made of them is the
## one made of the pictures. The first sheet of a look reads a picture a step, the next ones none; with the pictures
## forgotten while a sheet is built (a server's mods, Figure.forget) it goes on.
func _test_sprite_sheet_pictures_kept() -> void:
	var whole := Image.create_empty(img.get_width(), fh, false, Image.FORMAT_RGBA8)
	for name: String in look + [Figure.data().fists]:
		whole.blend_rect(Figure.layer(name), Rect2i(0, 0, img.get_width(), fh), Vector2i.ZERO)
	var naked := func(of: Image, frame: int) -> PackedByteArray:
		# Inside the outline: the pixels the layers themselves draw.
		var out := of.get_region(Rect2i(frame * fw, 0, fw, fh))
		for y in fh:
			for x in fw:
				if whole.get_pixel(frame * fw + x, y).a == 0.0:
					out.set_pixel(x, y, Color(0, 0, 0, 0))
		return out.get_data()
	_check([0, 9, 10, 23].all(func(frame: int) -> bool: return naked.call(img, frame) == naked.call(whole, frame)),
		"the sheet shows its layers, one over another")
	Figure.forget()
	var steps := []
	for i in 3:
		var f = Figure.new(look, {})
		f.keep_image = true
		steps.append(1)
		while not f.step():
			steps[i] += 1
			if i == 2 and steps[i] == 30:
				Figure.forget()
		_check(f.image.get_data() == img.get_data(), "the sheet is the same with its pictures %s" % ["read anew", "kept", "forgotten on the way"][i])
	# The look's five pictures, the fists, the oar before and behind the body, and the marks of the hands.
	_check(steps[0] == steps[1] + 9 and steps[2] == steps[1], "a picture is read in a step of its own, once: %s steps" % [steps])
	var bytes := 0
	for cells: Dictionary in Figure._layers.values():
		for pixels: PackedByteArray in cells.values():
			bytes += pixels.size()
	_check(bytes < 200000, "eight pictures are kept in %d KB" % (bytes / 1024))


## The bag's figure (FigurePreview) builds the standing frames alone (Figure.only): the whole sheet's
## first columns, pixel for pixel, in a sheet as narrow, with neither the sleeper nor the falls.
func _test_sprite_sheet_standing_only() -> void:
	var f = Figure.new(look, {})
	f.only = 2
	f.falls = false
	f.keep_image = true
	var steps := 1
	while not f.step():
		steps += 1
	var part: Image = f.image
	_check(f.target.columns == 2 and part.get_width() == 2 * fw and part.get_height() == 8 * fh,
		"the standing frames alone: a sheet two frames wide, eight directions")
	_check(part.get_data() == img.get_region(Rect2i(0, 0, 2 * fw, 8 * fh)).get_data(),
		"the standing frames alone are drawn as in the whole sheet")
	_check(not f.target.falls_made and steps <= 10, "the standing frames alone: no falls, a step a direction (%d steps)" % steps)


## The bag's figure draws each picture it shows into a texture of its own ring that the screen has not drawn lately,
## never into the one shown (drawn into, it held a PC's tap in the bag ~70 ms, the driver waiting for the frames queued,
## 2026-12-16; a texture made anew on each change held one ~40 ms, 2026-12-13), RING textures at most, and shows a sheet
## built before again at once, without building it.
func _test_preview_ring() -> void:
	var held_axe := {"sprite": "res://content/tools/axe/sprites/held/axe.png", "anim": "chop"}
	var preview = FigurePreview.new()
	preview.hold({}, {}, "right")
	preview.build_for(1 << 30)
	var ring: Array = preview._ring
	var first: Texture2D = preview.sheet.texture
	var bare: PackedByteArray = preview._image.get_data()
	var now := Engine.get_frames_drawn()
	var lately := now - FigurePreview.IDLE_FRAMES - 1
	# Drawn this frame: the screen's frames queued may still draw it.
	preview._drawn_in[0] = now
	preview.hold({}, held_axe, "right")
	var started: bool = preview._build != null
	preview.build_for(1 << 30)
	var armed: PackedByteArray = preview._image.get_data()
	_check(first != null and started and armed != bare and ring.size() == 2 and preview.sheet.texture == ring[1],
		"a thing put in the figure's hand builds its sheet anew, shown in another texture than the one drawn")
	preview._drawn_in[1] = now
	preview._drawn_in[0] = lately
	preview.hold({}, {}, "right")
	_check(preview._build == null and preview._image.get_data() == bare and preview.sheet.texture == first
		and ring.size() == 2, "the hand emptied again shows the sheet built before at once, in the texture the screen left")
	preview._drawn_in[0] = now
	preview.hold({}, held_axe, "right")
	_check(preview._image.get_data() == armed and ring.size() == FigurePreview.RING and preview.sheet.texture == ring[2],
		"with both drawn lately the ring takes a third texture")
	preview._drawn_in[2] = now
	preview.hold({}, {}, "right")
	var waited: bool = preview._waiting != null and preview.sheet.texture == ring[2] and preview._image.get_data() == armed
	preview._drawn_in[1] = lately
	preview._show_image(preview._waiting)
	_check(waited and ring.size() == FigurePreview.RING and preview._waiting == null and preview.sheet.texture == ring[1]
		and preview._image.get_data() == bare,
		"with every texture drawn lately the picture waits, the one before shown, and goes into the first one left")
	preview.free()


func _test_sprite_sheet_deaths() -> void:
	# The deaths: each falls over and ends lying across the frame, on its bottom, outlined
	# (Figure._fall_down); the figures of others have no falls.
	var lies := true
	var falls_over := true
	for death: String in ["die_sit", "die_back", "die_face"]:
		var frames: Array = s.animations[death].frames
		for r in 8:
			var last := img.get_region(Rect2i(int(frames[-1]) * fw, r * fh, fw, fh)).get_used_rect()
			lies = lies and last.size.x > last.size.y and last.end.y == fh and last.position.x > 0
			var first := img.get_region(Rect2i(int(frames[0]) * fw, r * fh, fw, fh)).get_used_rect()
			falls_over = falls_over and first.size.y > first.size.x
	_check(lies, "every death ends lying across the frame on its bottom, in every direction")
	_check(falls_over, "every death starts upright")
	_check(Figure.fall_left("e", false) and not Figure.fall_left("e", true) and not Figure.fall_left("w", false),
		"from the side the body falls backwards, or forwards face down")
	var no_falls := Figure.sheet(look, {}, false).texture.get_image()
	_check(not no_falls.get_region(Rect2i(81 * fw, 2 * fh, fw, fh)).get_used_rect().has_area(), "others' sheets leave the falls out")
	var drawn := 0
	for y in fh:
		for x in fw:
			if img.get_pixel(x, y).a > 0.5:
				drawn += 1
	_check(drawn > 80 and drawn < fw * fh / 2, "the standing frame is drawn with room around it")
	_check(img.get_pixel(fw / 2, fh - 1).a > 0.5, "the feet stand on the bottom row of the frame")
	var uv := s.frame_uv("s", "idle", 0.0)
	_check(uv == Vector4(0.0, 0.0, 1.0 / cols, 1.0 / 8.0), "the first frame is the top-left one")
	_check(s.frame_uv("s", "walk", 0.25) != s.frame_uv("s", "walk", 0.0), "walking changes frames in time")
	var w := s.frame_uv("w", "idle", 0.0)
	_check(w.z > 0.0 and is_equal_approx(w.y, 6.0 / 8.0), "west has a row of its own")
	var east := img.get_region(Rect2i(0, 2 * fh, fw, fh))
	east.flip_x()
	_check(east.get_data() == img.get_region(Rect2i(0, 6 * fh, fw, fh)).get_data(), "west is east mirrored when the hands are empty")
	_check(Figure.sheet(["body"]).texture.get_image().get_pixel(fw / 2 + 1, fh - 1) != img.get_pixel(fw / 2 + 1, fh - 1), "without boots the feet are bare")
	# The row of the west: lying on its side, the head to the west (in a bed its rows lie
	# its head the bed's way, Figure._lay_down).
	sleep = s.frame_at("w", "sleep", 0.0)
	lain = img.get_region(Rect2i(sleep.x * fw, sleep.y * fh, fw, fh)).get_used_rect()
	standing = img.get_region(Rect2i(0, 0, fw, fh)).get_used_rect()


func _test_sprite_sheet_soles() -> void:
	# Standing, the feet have no outline under them; lying, the soles get theirs.
	_check(lain.size == Vector2i(standing.size.y + 1, standing.size.x) and lain.end.y == standing.end.y,
		"asleep the figure lies on its side on the frame's bottom: %s, %s" % [lain, standing])
	var head_up := s.frame_at("n", "sleep", 0.0)
	var head_down := s.frame_at("s", "sleep", 0.0)
	var up: Image = img.get_region(Rect2i(head_up.x * fw, head_up.y * fh, fw, fh))
	var down: Image = img.get_region(Rect2i(head_down.x * fw, head_down.y * fh, fw, fh))
	down.flip_y()
	_check(up.get_used_rect().size == Vector2i(standing.size.x, standing.size.y + 1)
		and down.get_used_rect().size == up.get_used_rect().size,
		"in a bed along the screen it lies head up (north) or upside down (south): %s, %s" % [up.get_used_rect(), down.get_used_rect()])
	var whites := [0, 0]
	for y in fh:
		for x in fw:
			for i in 2:
				if img.get_pixel([0, sleep.x][i] * fw + x, y).is_equal_approx(Color.WHITE):
					whites[i] += 1
	_check(whites[0] > 0 and whites[1] == 0 and s.frame_at("n", "sleep", 0.0).x == sleep.x, "asleep its eyes are closed, whichever way it faced")
	# The soles stay open only in the walk, where a foot is off the ground: off it whatever
	# hangs low in a frame (a hand by the hips, a foot tucked up) has its outline under it.
	var mark := Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
	mark.fill(SpriteSheet.OUTLINE)
	dark = mark.get_pixel(0, 0)
	var walking := {}
	for f: Variant in Figure.data().animations.walk.frames:
		walking[int(f)] = true
	var unlined := 0
	var open_soles := 0
	for r in 8:
		for col in cols:
			if col == sleep.x:
				continue
			for y in range(fh - 3, fh - 1):
				for x in fw:
					var p := img.get_pixel(col * fw + x, r * fh + y)
					if p.a > 0.5 and p != dark and img.get_pixel(col * fw + x, r * fh + y + 1).a < 0.5:
						if walking.has(col):
							open_soles += 1
						else:
							unlined += 1
	_check(unlined == 0 and open_soles > 0, "off the walk all that hangs low is outlined under it, a foot lifted in the walk is not: %d, %d" % [unlined, open_soles])
	# Asleep the legs lie pressed together (the user's note of 2026-11-20): across the soles,
	# the frame's last column of the body, a single pixel of outline parts the feet.
	var parted := 0
	var gap := 0
	var seen := false
	for y in fh:
		var p := img.get_pixel(sleep.x * fw + lain.end.x - 2, sleep.y * fh + y)
		if p.a < 0.5:
			continue
		if p == dark:
			gap += 1 if seen else 0
		else:
			if gap > 0:
				parted = gap
			seen = true
			gap = 0
	_check(parted == 1, "asleep the legs lie together, a pixel of outline between the soles: %d" % parted)


func _test_sprite_sheet_clothes() -> void:
	# Naked in a loincloth; clothes worn show between the naked layers, a bag does not.
	var naked := Figure.dressed({})
	_check(naked == ["body", "loincloth", "hair"], "the figure is naked in a loincloth with nothing worn")
	var furs := Figure.dressed({"head": "tools:fur_hat", "body": "tools:fur_coat", "back": "tools:wicker_bag"})
	_check(furs.size() == 5 and furs[2].ends_with("worn/fur_coat.png") and furs[3] == "hair" and furs[4].ends_with("worn/fur_hat.png"),
		"a coat goes under the hair, a hat over it, a bag is not drawn: %s" % [furs])
	var coat := Figure.sheet(furs).texture.get_image()
	var bare := Figure.sheet(naked).texture.get_image()
	_check(coat.get_pixel(fw / 2, fh - 5) != bare.get_pixel(fw / 2, fh - 5), "the coat shows on the body")
	_test_looks()


func _test_sprite_sheet_hands() -> void:
	# The bare figure knows where its hands are; the one in use moves in the works.
	anchors = Figure.anchors()
	works = Figure.data().works
	chop = works.chop.columns
	_check(anchors[0][chop[0]].right.at != anchors[0][chop[1]].right.at, "the hand in use winds up and strikes")
	# The torso turns a pixel toward the swing (ChopArt), the other hand with it.
	var still: Vector2i = anchors[0][chop[0]].left.at - anchors[0][0].left.at
	_check(absi(still.x) <= 1 and still.y == 0, "the other hand stays put but for the torso's turn: %s" % [still])
	_check(anchors[2][0].right.front and not anchors[2][0].left.front, "facing east the right hand is near, the left far")
	_check(not anchors[4][0].right.front, "with the back turned a hand is behind the body")


func _test_sprite_sheet_rowing() -> void:
	# Rowing (RowArt) the body sits as in the sit, its feet where they were, so the two follow
	# each other without a jump; its fists are up on the oars' handles, the stroke moving them.
	var seated := s.frame_at("s", "sit", 0.0).x
	var rowed: Array = Figure.data().animations.row.frames
	var boots := Figure.layer("boots")
	var moved := 0
	var raised := 0
	for r in 8:
		var sat := boots.get_region(Rect2i(seated * fw, r * fh, fw, fh)).get_data()
		for f: Variant in rowed:
			if boots.get_region(Rect2i(int(f) * fw, r * fh, fw, fh)).get_data() != sat:
				moved += 1
			for hand in ["right", "left"]:
				if r in [0, 4] and anchors[r][int(f)][hand].at.y < anchors[r][seated][hand].at.y:
					raised += 1
	_check(moved == 0, "rowing, the feet stay where they sit: %d frames moved them" % moved)
	_check(raised == 4 * rowed.size(), "rowing, from the front and from behind both fists are up on the oars: %d of %d" % [raised, 4 * rowed.size()])
	_check(img.get_region(Rect2i(int(rowed[0]) * fw, 0, fw, fh)).get_data() != img.get_region(Rect2i(int(rowed[1]) * fw, 0, fw, fh)).get_data(),
		"the stroke moves the rower")
	# Paddling (PaddleArt) the feet stay as sat too, and the raft's oar is drawn in every
	# frame of it (player.yaml `oar` over the body, `oar_back` behind), in none other.
	var paddled: Array = Figure.data().animations.paddle.frames
	var oar := Figure.layer(Figure.data().oar)
	var oar_back := Figure.layer(Figure.data().oar_back)
	var oared := 0
	moved = 0
	for r in 8:
		var sat := boots.get_region(Rect2i(seated * fw, r * fh, fw, fh)).get_data()
		for f: Variant in paddled:
			if boots.get_region(Rect2i(int(f) * fw, r * fh, fw, fh)).get_data() != sat:
				moved += 1
			var at := Rect2i(int(f) * fw, r * fh, fw, fh)
			if oar.get_region(at).get_used_rect().has_area() or oar_back.get_region(at).get_used_rect().has_area():
				oared += 1
	_check(moved == 0 and oared == 8 * paddled.size(), "paddling, the feet stay where they sit and the oar shows in every frame: %d moved, %d of %d" % [moved, oared, 8 * paddled.size()])
	_check(not oar.get_region(Rect2i(0, 0, int(rowed[0]) * fw + fw, img.get_height())).get_used_rect().has_area(), "no oar in the frames before the paddling")
	_check(anchors[0][works.mow.columns[1]].left.is_empty(), "in a two-handed work the left hand holds the same thing")
	_check(Figure.opposite("se") == "sw" and Figure.opposite("w") == "e" and Figure.opposite("n") == "n", "opposite directions")


func _test_sprite_sheet_held() -> void:
	# Things held have sheets of their own, put at the hands.
	axe = {"sprite": "res://content/tools/axe/sprites/held/axe.png", "anim": "chop"}
	cell = Vector2i(Figure.data().held.cell[0], Figure.data().held.cell[1])
	_check(Figure.held_sheet(axe.sprite).get_size() == Vector2i(5, 8) * cell, "a tool's sheet: carried and its four frames, in eight directions")
	var armed := Figure.sheet(look, {"right": axe, "active": "right"})
	with_axe = armed.texture.get_image()
	_check(with_axe.get_region(Rect2i(0, 0, fw, fh)).get_data() != img.get_region(Rect2i(0, 0, fw, fh)).get_data(), "a held tool shows")
	_check(with_axe.get_region(Rect2i(chop[0] * fw, 0, fw, fh)).get_data() != with_axe.get_region(Rect2i(chop[1] * fw, 0, fw, fh)).get_data(), "a chop winds up and strikes")
	var slash: Array = works.slash.columns
	_check(with_axe.get_region(Rect2i(slash[0] * fw, 0, fw, fh)).get_data() != img.get_region(Rect2i(slash[0] * fw, 0, fw, fh)).get_data(), "in another work a tool is carried")
	var west := with_axe.get_region(Rect2i(0, 6 * fh, fw, fh))
	west.flip_x()
	_check(west.get_data() != with_axe.get_region(Rect2i(0, 2 * fh, fw, fh)).get_data(), "a tool stays in its hand when the body turns west")
	# The left hand in use: each direction is the opposite one, mirrored, hands swapped.
	var lefty := Figure.sheet(look, {"left": axe, "active": "left"}).texture.get_image()
	var mirrored := with_axe.get_region(Rect2i(chop[1] * fw, 6 * fh, fw, fh))
	mirrored.flip_x()
	_check(lefty.get_region(Rect2i(chop[1] * fw, 2 * fh, fw, fh)).get_data() == mirrored.get_data(), "an axe in the left hand chops as the right one mirrored")
	var lump := {"icon": "test:nothing", "picture": null, "anim": "reach"}
	var steps = Figure.new(look, {"left": axe, "right": lump, "active": "left"})
	var count := 0
	while not steps.step():
		count += 1
	_check(count == 8 * ceili(cols / float(Figure.PART)) + 8 and steps.target.texture.get_image().get_data() == Figure.sheet(look, steps.held, true).texture.get_image().get_data(),
		"a sheet built a part of a row a step is the one built at once")
	_check(Figure.icon_turns("test:nothing", null)[0].get_used_rect().has_area(), "a thing without a picture is a lump")


## A thing thrown (Player.throw): the sheet of the throw's columns alone (Figure.first) is drawn as they are in the
## whole one and its frames are found by the same numbers; the thing is in the hand until the strike (`until`), then
## the hand is as empty as in a swing with nothing in it.
func _test_sprite_sheet_thrown() -> void:
	var bottle := {"sprite": "res://content/resources/bottle/sprites/held/message_bottle.png", "anim": PlayerScript.THROW,
		"until": PlayerScript.LOOSE}
	var hands := {"left": {}, "right": bottle, "active": "right"}
	var columns: Array = works[PlayerScript.THROW].columns
	var f = Figure.new(look, hands)
	f.first = columns[0]
	f.only = columns.size()
	f.keep_image = true
	var steps := 1
	while not f.step():
		steps += 1
	var part: Image = f.image
	var whole := Figure.sheet(look, hands).texture.get_image()
	var of := Rect2i(columns[0] * fw, 0, columns.size() * fw, 8 * fh)
	_check(part.get_size() == of.size and part.get_data() == whole.get_region(of).get_data(),
		"the throw's frames alone are drawn as in the whole sheet")
	_check(steps <= 10, "in a step a direction (%d steps)" % steps)
	var uv: Vector4 = f.target.frame_uv("e", PlayerScript.THROW, 2.5)
	_check(uv.is_equal_approx(Vector4(0.5, 2.0 / 8.0, 0.25, 1.0 / 8.0)), "a sheet of a few columns finds its frames by their numbers in the whole one (%s)" % uv)
	var held := []
	for c: int in columns:
		var r := Rect2i(c * fw, 0, fw, 8 * fh)
		held.append(whole.get_region(r).get_data() != img.get_region(r).get_data())
	_check(held == [true, true, false, false], "the bottle is in the hand until the strike, then the hand is empty: %s" % [held])
	var right := Figure.hand_in(look, {"active": "right"}, "w", PlayerScript.THROW, 1)
	var left := Figure.hand_in(look, {"active": "left"}, "e", PlayerScript.THROW, 1)
	_check(left == Vector2i(fw - 1 - right.x, right.y) and right != Vector2i(fw, fh) / 2,
		"the hand that throws is found, the left one as the right one mirrored (%s, %s)" % [left, right])


func _test_sprite_sheet_icon_and_light() -> void:
	# A thing without a sheet is its icon, made small and turned with the hand.
	var icon := Image.create_empty(12, 12, false, Image.FORMAT_RGBA8)
	icon.fill(Color(0, 0, 0, 0))
	icon.fill_rect(Rect2i(5, 1, 2, 10), Color.RED)
	var turns: Array = Figure.icon_turns("test:stick", icon)
	var small: Image = turns[0]
	_check(small.get_width() <= Figure.data().held.icon and small.get_height() <= Figure.data().held.icon, "an icon in a hand is made small")
	var lying: Rect2i = turns[2].get_used_rect()
	_check(lying.size.x > lying.size.y and small.get_used_rect().size.y > small.get_used_rect().size.x, "an icon turns a quarter on its side")
	var stick := {"icon": "test:stick", "picture": icon, "anim": "chop"}
	var swung := Figure.sheet(look, {"right": stick, "active": "right"}).texture.get_image()
	_check(swung.get_region(Rect2i(chop[0] * fw, 2 * fh, fw, fh)).get_data() != swung.get_region(Rect2i(chop[2] * fw, 2 * fh, fw, fh)).get_data(),
		"an icon swings with the hand in its work")
	# A light held burns at the brightest pixel of what gives it (its sheet's frame or its
	# icon: a torch, a candle, a lantern), behind the body where the hand holds it behind,
	# so the body hides its flame (Player.flames_behind).
	var torch := {"sprite": "res://content/tools/torch/sprites/held/torch.png", "anim": "", "light": true}
	var lit := Figure.sheet(look, {"right": torch, "active": "right"})
	var held_behind := {}
	for way: String in lit.directions:
		var at: Variant = lit.spots.get(Vector2i(0, lit.directions.find(way)))
		held_behind[way] = at[0].z if at is Array and at.size() == 1 else -1
	_check(held_behind.n == 1 and held_behind.w == 1 and held_behind.s == 0 and held_behind.e == 0,
		"a torch burns behind the body seen from behind and in the far hand, before it in the near one: %s" % [held_behind])
	var lamp := {"icon": "test:stick", "picture": icon, "anim": "", "light": true}
	var lamp_lit := Figure.sheet(look, {"right": lamp, "active": "right"})
	_check(lamp_lit.spots.get(Vector2i(0, lamp_lit.directions.find("s")), []).size() == 1, "a light held as an icon burns too")
	# A sheet whose frames all stood upright put the flame of a tar torch on the head.
	var tar := Figure.held_sheet("res://content/tools/tar_torch/sprites/held/tar_torch.png")
	_check(tar.get_region(Rect2i(Vector2i.ZERO, cell)).get_data() != tar.get_region(Rect2i(Vector2i(0, 2) * cell, cell)).get_data(),
		"a tar torch leans with the hand as a torch does")


func _test_sprite_sheet_blade_trail() -> void:
	# A blade leaves a trail in its work's frames: over the figure and its outline where the
	# blade is in front of the body, behind them (only where the frame is empty) where the
	# blade is behind it, as seen from behind.
	var sword := {"sprite": "res://content/tools/sword/sprites/held/sword.png", "anim": "slash", "trail": true}
	var trailed := Figure.sheet(look, {"right": sword, "active": "right"}).texture.get_image()
	var untrailed := Figure.sheet(look, {"right": {"sprite": sword.sprite, "anim": "slash"}, "active": "right"}).texture.get_image()
	trail = Figure.layer(Figure.data().trail)
	var streaked := 0
	var behind := 0
	var wrong := 0
	for row in 8:
		var marks: Array = Figure.anchors()[row]
		for c: int in works.slash.columns:
			var back: bool = not marks[c].right.is_empty() and not marks[c].right.front
			for y in range(row * fh, row * fh + fh):
				for x in range(c * fw, c * fw + fw):
					if trail.get_pixel(x, y).a < 0.5:
						continue
					streaked += 1
					var shows: bool = trailed.get_pixel(x, y) == trail.get_pixel(x, y)
					var empty: bool = untrailed.get_pixel(x, y).a == 0.0
					if back:
						behind += 0 if empty else 1
						wrong += 1 if shows != empty else 0
					else:
						wrong += 0 if shows else 1
	_check(streaked > 0 and behind > 0 and wrong == 0,
		"a blade's trail shows over the figure, or behind it as seen from behind: %d of %d pixels wrong" % [wrong, streaked])
	_check(trailed.get_region(Rect2i(0, 0, fw, fh)).get_data() == untrailed.get_region(Rect2i(0, 0, fw, fh)).get_data()
		and trailed.get_data() != untrailed.get_data(), "a trail shows only in the work, only of a thing that leaves one")


func _test_sprite_sheet_scythe() -> void:
	# A scythe is drawn as each frame of the mow draws it (MowArt `scythe`), in both hands:
	# its blade hangs from the snath's end down to the ground, whole in every frame (the
	# frame's edge cuts nothing off it, with a wider body too: its place does not follow that
	# body's hands).
	var scythe := {"sprite": "res://content/tools/scythe/sprites/held/scythe.png", "anim": "mow", "trail": true}
	var mow: Array = works.mow.columns
	var mowing := Figure.sheet(look, {"right": scythe, "active": "right"}).texture.get_image()
	var wide := Figure.sheet(Figure.dressed({}, {"build": "stocky"}), {"right": scythe, "active": "right"}).texture.get_image()
	var steel := Color("c3c8cc").to_rgba32()
	var blades := {}
	var hung := 0
	var both := 0
	for row in 8:
		for c: int in mow:
			both += 1 if anchors[row][c].left.is_empty() else 0
			var top := fh
			var low := -1
			var whole := [0, 0]
			for y in fh:
				for x in fw:
					if mowing.get_pixel(c * fw + x, row * fh + y).to_rgba32() == steel:
						top = mini(top, y)
						low = maxi(low, y)
						whole[0] += 1
					if wide.get_pixel(c * fw + x, row * fh + y).to_rgba32() == steel:
						whole[1] += 1
			blades[whole[0]] = true
			blades[whole[1]] = true
			hung += 1 if top >= fh - 7 and low >= fh - 3 else 0
	_check(hung == 8 * mow.size(), "a scythe's blade hangs down to the ground all through the mow: in %d frames of %d" % [hung, 8 * mow.size()])
	_check(blades.size() == 1 and not blades.has(0), "a scythe's blade is whole in every frame, with a wider body too: %s of its pixels show" % [blades.keys()])
	_check(both == 8 * mow.size(), "mowing, both hands hold the scythe: in %d frames of %d" % [both, 8 * mow.size()])
	# The hands hold the snath at its middle, not at its end: seen from the side its wood
	# (ToolArt.INK `w`) shows on both sides of the hand, toward the blade and past the fists.
	var wood := Color("84593a").to_rgba32()
	var middle := 0
	for c: int in mow:
		var hand: Vector2i = anchors[2][c].right.at
		var before := false
		var past := false
		for y in fh:
			for x in fw:
				if mowing.get_pixel(c * fw + x, 2 * fh + y).to_rgba32() == wood and img.get_pixel(c * fw + x, 2 * fh + y).to_rgba32() != wood:
					before = before or x < hand.x
					past = past or x > hand.x
		middle += 1 if before and past else 0
	_check(middle == mow.size(), "a scythe is held at the middle of its snath: from the side in %d frames of %d" % [middle, mow.size()])
	# Its trail shows on the strike alone (the mow's third frame): from the front and the
	# side over the figure (the blade passes in front of the feet), behind it as seen from
	# behind.
	var unswept := Figure.sheet(look, {"right": {"sprite": scythe.sprite, "anim": "mow"}, "active": "right"}).texture.get_image()
	var swept := 0
	var early := 0
	var over_feet := 0
	var amiss := 0
	for row in 8:
		for i in mow.size():
			var c: int = mow[i]
			var back: bool = not anchors[row][c].right.is_empty() and not anchors[row][c].right.front
			for y in range(row * fh, row * fh + fh):
				for x in range(c * fw, c * fw + fw):
					if trail.get_pixel(x, y).a < 0.5:
						continue
					if i != 2:
						early += 1
						continue
					swept += 1
					var shows: bool = mowing.get_pixel(x, y) == trail.get_pixel(x, y)
					var empty: bool = unswept.get_pixel(x, y).a == 0.0
					if back:
						amiss += 1 if shows != empty else 0
					else:
						amiss += 0 if shows else 1
						over_feet += 0 if empty else 1
	_check(swept > 0 and early == 0, "a scythe leaves its trail on the strike alone: %d of its pixels in other frames" % early)
	_check(over_feet > 0 and amiss == 0,
		"a scythe's trail passes in front of the figure, or behind it as seen from behind: %d of %d pixels wrong, %d over the figure" % [amiss, swept, over_feet])


func _test_sprite_sheet_bow() -> void:
	# A bow is drawn as each frame of its shot draws it (AimArt `bow`: nocked, drawn back,
	# loosed), and the other hand, which draws the string, shows nothing of its own.
	bow = {"sprite": "res://content/tools/bow/sprites/held/wooden_bow.png", "anim": "aim"}
	var aim: Array = works.aim.columns
	_check(anchors[0][aim[1]].left.is_empty() and not anchors[0][0].left.is_empty(), "shooting a bow, the other hand draws the string")
	var shooting := Figure.sheet(look, {"right": bow, "active": "right"}).texture.get_image()
	_check(shooting.get_region(Rect2i(aim[0] * fw, 2 * fh, fw, fh)).get_data() != shooting.get_region(Rect2i(aim[1] * fw, 2 * fh, fw, fh)).get_data()
		and shooting.get_region(Rect2i(aim[1] * fw, 2 * fh, fw, fh)).get_data() != shooting.get_region(Rect2i(aim[2] * fw, 2 * fh, fw, fh)).get_data(),
		"a bow is drawn back, then loosed")
	var two := Figure.sheet(look, {"left": axe, "right": bow, "active": "right"}).texture.get_image()
	var shown := 0
	for row in 8:
		for c: int in aim:
			var r := Rect2i(c * fw, row * fh, fw, fh)
			shown += 0 if two.get_region(r).get_data() == shooting.get_region(r).get_data() else 1
	_check(shown == 0 and two.get_region(Rect2i(0, 0, fw, fh)).get_data() != shooting.get_region(Rect2i(0, 0, fw, fh)).get_data(),
		"shooting a bow, the other hand's thing is put away: in %d frames it shows" % shown)
	# A bow has no dark edge of its own where the figure's outline goes, which made a line two
	# pixels thick: shooting, a block of two by two dark pixels is only where the figure has
	# one without the bow.
	var lined := Image.create_empty(3, 2, false, Image.FORMAT_RGBA8)
	lined.fill_rect(Rect2i(0, 0, 2, 2), dark)
	var thick := 0
	for row in 8:
		for c: int in aim:
			for y in range(row * fh, row * fh + fh - 1):
				for x in range(c * fw, c * fw + fw - 1):
					if _dark_block(shooting, x, y) and not _dark_block(img, x, y):
						thick += 1
	_check(thick == 0 and _dark_block(lined, 0, 0) and not _dark_block(lined, 1, 0),
		"a bow's own edge does not double the figure's outline: %d places two pixels thick" % thick)
	# The bow's string (ToolArt.INK `s`) never runs over the legs, the frame's last two rows:
	# turned, the bow's lower end is under the frame's edge and the string ends at the limb.
	var string := Color("e2dfc8").to_rgba32()
	var strung := 0
	var on_legs := 0
	for row in 8:
		for c: int in aim:
			for y in range(row * fh, row * fh + fh):
				for x in range(c * fw, c * fw + fw):
					var under := img.get_pixel(x, y)
					if shooting.get_pixel(x, y).to_rgba32() != string or under.to_rgba32() == string:
						continue
					strung += 1
					if y >= row * fh + fh - 2 and under.a > 0.5 and under != dark:
						on_legs += 1
	_check(strung > 0 and on_legs == 0, "a bow's string never runs over the legs: %d of its %d pixels do" % [on_legs, strung])


func _test_sprite_sheet_edges() -> void:
	# Nothing spills over a frame's edge: what is on it is outline next to the figure.
	var spilled := 0
	for row in 8:
		for c in cols:
			var r := Rect2i(c * fw, row * fh, fw, fh)
			for y in range(r.position.y, r.end.y):
				for x in range(r.position.x, r.end.x):
					var edge := x == r.position.x or x == r.end.x - 1 or y == r.position.y or y == r.end.y - 1
					if not edge or with_axe.get_pixel(x, y).a < 0.5:
						continue
					var inside := false
					for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
						var n := Vector2i(x, y) + d
						inside = inside or (r.has_point(n) and with_axe.get_pixelv(n).a > 0.5 and with_axe.get_pixelv(n) != SpriteSheet.OUTLINE)
					if not inside:
						spilled += 1
	_check(spilled == 0, "the outline keeps within each frame")


func _test_sprite_sheet_work_once() -> void:
	# The player plays the work of the thing in the hand in use once, then stands again.
	p = PlayerScript.new()
	p.sheet = s
	p.body.on_ground = true
	p.held = {"left": {"sprite": "res://content/tools/shovel/sprites/held/shovel.png", "anim": "dig"}, "right": axe, "active": "left"}
	p.work("", 0.4, Vector3(-5.0, 0.0, 0.0))
	_check(p.work_kind == "dig" and p.facing == "w", "a shovel digs, turned towards the cell")
	p.animate(Vector2.ZERO, 0.0, 0.1)
	_check(p.anim == "dig", "the work plays")
	p.animate(Vector2.ZERO, 0.0, 0.5)
	_check(p.anim == "idle" and p.work_kind == "", "after the swing the body stands again")
	p.held.active = "right"
	p.work("", 0.4)
	_check(p.work_kind == "chop", "an axe chops")
	p.held.right = bow
	_check(p.work_kind_for("") == "aim" and p.work_kind_for("dig") == "dig", "a bow shoots (its arrow leaves on the third frame, Controls)")
	_check(p.work_kind_for("juggle") == "reach", "a work unknown here (told by another player's newer game) is a reach")
	# A throw's last frame stays while what is left in the hands is being drawn, until the player walks off.
	p.whole = s
	p.work_kind = ""
	p.work(PlayerScript.THROW, 0.7)
	p._build = Figure.new(look, {})
	p.animate(Vector2.ZERO, 0.0, 5.0)
	_check(p.anim == PlayerScript.THROW and p.work_kind == PlayerScript.THROW, "a throw past its end waits for the hands' new sheet")
	p.animate(Vector2.RIGHT, Body.SPEED, 0.05)
	_check(p.anim == "walk" and p.work_kind == "", "but not once the player walks")
	p._build = null
	p.held.right = axe
	p.held.active = "left"
	p.held.left = {}
	p.work_kind = ""
	p.work("", 0.4)
	_check(p.work_kind == "reach", "bare hands reach")
	p.work_kind = ""
	p.body.on_ground = false
	p.body.velocity_y = 1.0
	p.animate(Vector2.ZERO, 0.0, 0.1)
	var rising := s.frame_uv(p.facing, p.anim, p.anim_time)
	p.body.velocity_y = -1.0
	p.animate(Vector2.ZERO, 0.0, 0.1)
	_check(p.anim == "jump" and rising != s.frame_uv(p.facing, p.anim, p.anim_time), "a jump goes up, then comes down")
	p.body.swimming = true
	p.animate(Vector2.ZERO, 0.0, 0.1)
	_check(p.anim == "swim", "in deep water the body swims")


func _test_sprite_sheet_walk_pace() -> void:
	# The walk goes as fast as the body really goes: half the pace, half the frames; a
	# body held by a wall still marches in place, slowly; a jolt of the position is eased.
	p.body.swimming = false
	p.body.on_ground = true
	var walked := []
	for pace in [Body.SPEED, Body.SPEED * 0.5, 0.0]:
		p.anim = "idle"
		p.animate(Vector2(1.0, 0.0), pace, 0.05)
		var t0: float = p.anim_time
		for i in 10:
			p.animate(Vector2(1.0, 0.0), pace, 0.05)
		walked.append(p.anim_time - t0)
	_check(p.anim == "walk" and is_equal_approx(walked[1] * 2.0, walked[0]), "the walk plays at the pace the body goes")
	_check(walked[2] > 0.0 and walked[2] < walked[1], "pushing against a wall the legs march slowly")
	var before: float = p.gait
	p.animate(Vector2(1.0, 0.0), Body.SPEED * 50.0, 0.016)
	_check(p.gait < before + Body.SPEED, "a jump of the position does not spin the legs")
	p.free()


# Whether the four pixels from (x, y) right and down are all as dark as the outline or the
# darkest ink of a held thing: a line two pixels thick.
func _dark_block(img: Image, x: int, y: int) -> bool:
	for at: Vector2i in [Vector2i(x, y), Vector2i(x + 1, y), Vector2i(x, y + 1), Vector2i(x + 1, y + 1)]:
		var p := img.get_pixelv(at)
		if p.a < 0.5 or p.v > 0.25:
			return false
	return true


## The gestures' frames (GestureArt): waving, one hand is up by the head in every
## direction and goes a pixel out and back, the other stays where it is standing, so what
## it holds does not move; nodding, the head goes a pixel down over the collar and the body
## stands.
func _test_gestures() -> void:
	var s := Figure.sheet(["body", "hair"])
	var img := s.texture.get_image()
	var fw := s.frame_size.x
	var fh := s.frame_size.y
	var wave: Array = Figure.data().animations.wave.frames
	var anchors: Array = Figure.anchors()
	var bad := []
	for row in 8:
		var stand: Dictionary = anchors[row][0]
		var frames := [anchors[row][int(wave[0])], anchors[row][int(wave[1])]]
		var up := ""
		for hand: String in ["right", "left"]:
			if stand[hand].at.y - frames[0][hand].at.y >= 3 and stand[hand].at.y - frames[1][hand].at.y >= 3:
				up = hand
		var other := "left" if up == "right" else "right"
		var swung: bool = up != "" and frames[0][up].at != frames[1][up].at
		var kept: bool = up != "" and frames[0][other].at == stand[other].at and frames[1][other].at == stand[other].at
		var drawn := img.get_region(Rect2i(int(wave[0]) * fw, row * fh, fw, fh)).get_data() != img.get_region(Rect2i(int(wave[1]) * fw, row * fh, fw, fh)).get_data()
		if not (swung and kept and drawn):
			bad.append(row)
	_check(bad.is_empty(), "waving, a hand is up by the head and moves, the other stays put, in every direction: wrong in rows %s" % [bad])
	var nod := int(Figure.data().animations.nod.frames[1])
	var moved := []
	for row in 8:
		var standing := img.get_region(Rect2i(0, row * fh, fw, fh))
		var nodding := img.get_region(Rect2i(nod * fw, row * fh, fw, fh))
		var lower := nodding.get_used_rect().position.y == standing.get_used_rect().position.y + 1
		var legs := Rect2i(0, fh - 3, fw, 3)
		var still: bool = standing.get_region(legs).get_data() == nodding.get_region(legs).get_data() \
			and anchors[row][nod] == anchors[row][0]
		if not (lower and still):
			moved.append(row)
	_check(moved.is_empty(), "nodding, the head goes a pixel down and the body stands, in every direction: wrong in rows %s" % [moved])
	# What the body wears does not show over the head: the chin, a pixel down, over the collar.
	var shirt := Figure.layer("shirt")
	var body := Figure.layer("body")
	var covered := []
	for row in 8:
		var collar := row * fh + shirt.get_region(Rect2i(0, row * fh, fw, fh)).get_used_rect().position.y
		for x in fw:
			if body.get_pixel(x, collar - 1).a > 0.5 and shirt.get_pixel(nod * fw + x, collar).a > 0.5:
				covered.append(row)
				break
	_check(covered.is_empty(), "nodding, no shirt shows over the chin: wrong in rows %s" % [covered])
	# Shaking the head: the body stands (the legs and the hands' marks as standing), the head
	# turns one way and the other and goes at most a pixel aside between the two frames.
	var shake: Array = Figure.data().animations.shake.frames
	var shaken := []
	for row in 8:
		var standing := img.get_region(Rect2i(0, row * fh, fw, fh))
		var a := img.get_region(Rect2i(int(shake[0]) * fw, row * fh, fw, fh))
		var b := img.get_region(Rect2i(int(shake[1]) * fw, row * fh, fw, fh))
		var legs := Rect2i(0, fh - 3, fw, 3)
		var still: bool = a.get_region(legs).get_data() == standing.get_region(legs).get_data() \
			and b.get_region(legs).get_data() == standing.get_region(legs).get_data() \
			and anchors[row][int(shake[0])] == anchors[row][0] and anchors[row][int(shake[1])] == anchors[row][0]
		var turned := a.get_data() != b.get_data()
		var aside := absi(a.get_used_rect().position.x - b.get_used_rect().position.x) + absi(a.get_used_rect().end.x - b.get_used_rect().end.x)
		if not (still and turned and aside <= 2):
			shaken.append(row)
	_check(shaken.is_empty(), "shaking the head, the body stands and the head turns, a pixel aside at most, in every direction: wrong in rows %s" % [shaken])
	# Pointing: one hand out from the body and up from where it hangs, the other where it stands,
	# the legs as standing.
	var point := int(Figure.data().animations.point.frames[0])
	var pointing := []
	for row in 8:
		var stand: Dictionary = anchors[row][0]
		var at: Dictionary = anchors[row][point]
		var out := ""
		for hand: String in ["right", "left"]:
			if at[hand].at.y < stand[hand].at.y and at[hand].at != stand[hand].at:
				out = hand
		var other := "left" if out == "right" else "right"
		# The feet's row: a hand hanging reaches the rows over it.
		var legs := Rect2i(0, fh - 1, fw, 1)
		var still: bool = img.get_region(Rect2i(point * fw, row * fh, fw, fh)).get_region(legs).get_data() \
			== img.get_region(Rect2i(0, row * fh, fw, fh)).get_region(legs).get_data()
		if out == "" or at[other].at != stand[other].at or not still:
			pointing.append(row)
	_check(pointing.is_empty(), "pointing, one hand is up and out, the other and the legs as standing, in every direction: wrong in rows %s" % [pointing])
	# Beckoning: the same hand out in both frames and a pixel higher in the second, the other where
	# it stands.
	var beckon: Array = Figure.data().animations.beckon.frames
	var beckoning := []
	for row in 8:
		var stand: Dictionary = anchors[row][0]
		var a: Dictionary = anchors[row][int(beckon[0])]
		var b: Dictionary = anchors[row][int(beckon[1])]
		var out := ""
		for hand: String in ["right", "left"]:
			if a[hand].at.y < stand[hand].at.y and b[hand].at == a[hand].at + Vector2i.UP:
				out = hand
		var other := "left" if out == "right" else "right"
		if out == "" or a[other].at != stand[other].at or b[other].at != stand[other].at:
			beckoning.append(row)
	_check(beckoning.is_empty(), "beckoning, one hand is out and lifts a pixel, the other stays, in every direction: wrong in rows %s" % [beckoning])
	# Bowing: the head lower halfway and lower again at the bottom, the feet as standing.
	var bow: Array = Figure.data().animations.bow.frames
	var bowed := []
	for row in 8:
		var top := []
		for col: int in [0, int(bow[0]), int(bow[1])]:
			top.append(img.get_region(Rect2i(col * fw, row * fh, fw, fh)).get_used_rect().position.y)
		var feet := Rect2i(0, fh - 1, fw, 1)
		var still: bool = img.get_region(Rect2i(int(bow[1]) * fw, row * fh, fw, fh)).get_region(feet).get_data() \
			== img.get_region(Rect2i(0, row * fh, fw, fh)).get_region(feet).get_data()
		if not (top[1] == top[0] + 1 and top[2] == top[0] + 2 and still):
			bowed.append(row)
	_check(bowed.is_empty(), "bowing, the head goes a pixel and two down, the feet stay, in every direction: wrong in rows %s" % [bowed])
	# Clapping: the hands out apart, then no farther apart (from the front met in the middle,
	# three pixels nearer each), the feet as standing.
	var clap: Array = Figure.data().animations.clap.frames
	var clapped := []
	for row in 8:
		var apart: Dictionary = anchors[row][int(clap[0])]
		var met: Dictionary = anchors[row][int(clap[1])]
		var wide := absi(apart.right.at.x - apart.left.at.x)
		var near := absi(met.right.at.x - met.left.at.x)
		var feet := Rect2i(0, fh - 1, fw, 1)
		var still := true
		for col: int in [int(clap[0]), int(clap[1])]:
			still = still and img.get_region(Rect2i(col * fw, row * fh, fw, fh)).get_region(feet).get_data() \
				== img.get_region(Rect2i(0, row * fh, fw, fh)).get_region(feet).get_data()
		if near > wide or not still or (row == 0 and wide - near != 6):
			clapped.append(row)
	_check(clapped.is_empty(), "clapping, the hands come together, from the front three pixels each, the feet stay, in every direction: wrong in rows %s" % [clapped])


## The looks picked (Looks): their layers in the hair slot, their colours swapped by the
## shader (Figure.swaps), never found in the clothes or the things held.
func _test_looks() -> void:
	var looks := {"skin": 7, "hair": "mohawk", "hair_colour": 9, "eyes": 3, "face": "beard", "on_face": "glasses"}
	_check(Figure.dressed({}, looks) == ["body", "loincloth", "face/beard", "hair/mohawk", "face/glasses"]
		and Figure.dressed({"head": "tools:fur_hat"}, {"hair": "bald"})[-1].ends_with("worn/fur_hat.png")
		and not Figure.dressed({}, {"hair": "bald"}).any(func(l: String) -> bool: return l.begins_with("hair")),
		"the looks' layers go in the hair slot, the face under and over the hair, a hat over all; bald has none")
	_check(Figure.swaps({})[0].is_empty() and Figure.swaps(Looks.default_look())[0].is_empty(), "the default look swaps nothing")
	_test_forms()
	var s := Figure.swaps(looks)
	_check(s[0].size() == s[1].size() and s[0].size() >= 7 and s[0].size() <= Figure.SWAPS_MAX, "a look swaps its colours: %d" % s[0].size())
	# Every colour swapped is in the looks' pictures (the face's made ones too), and in no
	# other: the clothes and the tools' sheets keep theirs.
	var keys := {}
	for c: Vector3 in Figure._colours(Looks.default_look()):
		keys[Color8(int(c.x), int(c.y), int(c.z))] = true
	var found := {}
	var paths: Array = ["body"]
	for id in Looks.ids("hair") + Looks.ids("face").slice(1) + Looks.ids("on_face").slice(1):
		paths.append(("hair/" if Looks.data().hair.has(id) else "face/") + id)
	for name: String in paths:
		var path := "%s/player/%s.png" % [Figure.SPRITES, name]
		if Content.exists(path):
			_colours_in(Content.picture(path), keys, found)
	_check(found.size() == keys.size(), "each colour swapped is drawn somewhere: %d of %d" % [found.size(), keys.size()])
	var stray := {}
	var others: Array = []
	for name in ["loincloth", "shirt", "trousers", "boots"]:
		others.append("%s/player/%s.png" % [Figure.SPRITES, name])
		for form: String in ["stocky_straight", "thin_bust", "normal_curvy"]:
			others.append("%s/player/forms/%s/%s.png" % [Figure.SPRITES, form, name])
	for item in Items.BY_ID.values():
		if item.get("look", "") != "":
			others.append(Content.asset(item, "sprites/worn/%s.png" % item.look))
		if item.get("sprite", "") != "":
			others.append(Content.asset(item, "sprites/held/%s.png" % item.sprite))
	for path: String in others:
		if Content.exists(path):
			var before := stray.size()
			_colours_in(Content.picture(path), keys, stray)
			if stray.size() > before:
				_check(false, "%s has a colour of the looks, which the shader would swap" % path)
	_test_dye_keys(paths.map(func(n: String) -> String: return "%s/player/%s.png" % [Figure.SPRITES, n]) + others)


## The key colours of the clothes that can be dyed (Figure.dye_key): each such picture
## is drawn in its own slot's, every other picture in none; the colours shown for them
## are the cloth's, or the dye's.
func _test_dye_keys(paths: Array) -> void:
	var keys := {}
	for on: String in Figure.DYE_SLOTS:
		for i in 3:
			keys[Figure.dye_key(on, i)] = on
	var mine := {}
	for item in Items.BY_ID.values():
		if Items.dyeable(item.id):
			mine[Content.asset(item, "sprites/worn/%s.png" % item.look)] = item.wear_on
	_check(mine.size() >= 15, "clothes and beads can be dyed: %d" % mine.size())
	for path: String in paths:
		if not Content.exists(path):
			continue
		var found := {}
		_colours_in(Content.picture(path), keys, found)
		var slots := {}
		for c: Color in found:
			slots[keys[c]] = true
		if mine.has(path):
			_check(slots.keys() == [mine[path]], "%s is drawn in the key colours of its slot %s: %s" % [path, mine[path], slots.keys()])
		elif not found.is_empty():
			_check(false, "%s has key colours of clothes dyed, which the shader would swap" % path)
	var plain := Figure.dye_colours({"body": "tools:linen_shirt"})
	var black := Figure.dye_colours({"body": "tools:linen_shirt"}, {"body": "plants:dye_black"})
	var ring := Figure.dye_colours({"wrists": "tools:copper_ring"}, {"wrists": "plants:dye_black"})
	var at := Figure.DYE_SLOTS.find("body") * 3
	_check(plain.size() == 21 and plain[at] == Vector3(0xe8, 0xe0, 0xcc) and black[at + 2] == Vector3(0x20, 0x1c, 0x20)
		and ring[Figure.DYE_SLOTS.find("wrists") * 3] == Vector3.ZERO,
		"a shirt shows its own linen, dyed the dye's shades; a ring is not dyed")


## The body's forms (Looks build, figure): their own pictures where drawn, else the
## build straight's, else the plain ones; the hands of a wider build hang further out.
func _test_forms() -> void:
	_check(Figure.dressed({}, Looks.default_look())[0] == "body" and Figure.form_for({"build": "thin", "figure": "bust"}) == "thin_bust",
		"the plain form draws the plain layers")
	var stocky := Figure.dressed({"body": "tools:fur_coat", "feet": "tools:fur_boots"}, {"build": "stocky"})
	_check(stocky[0] == "forms/stocky_straight/body" and stocky.any(func(l: String) -> bool: return l.ends_with("worn/fur_coat/stocky_straight.png"))
		and stocky.any(func(l: String) -> bool: return l.ends_with("worn/fur_boots.png")),
		"a form's clothes are drawn for it, else the plain ones: %s" % [stocky])
	_check(Figure.form_of(stocky) == "stocky_straight" and Figure.form_of(["body"]) == "", "a look knows its form")
	var size := Figure.layer("body").get_size()
	for name: String in ["forms/thin_bust/body", "forms/thin_bust/fists", "forms/normal_bust/hands", "forms/stocky_curvy/hands"]:
		_check(Figure.layer(name) != null and Figure.layer(name).get_size() == size, "a form's layer is found: " + name)
	_check(Figure.layer("forms/thin_bust/fists").get_data() == Figure.layer("forms/thin_straight/fists").get_data()
		and Figure.layer("forms/thin_bust/body").get_data() != Figure.layer("forms/thin_straight/body").get_data(),
		"a figure draws its own body, its build's arms")
	var plain: Array = Figure.anchors()
	var wide: Array = Figure.anchors("stocky_straight")
	_check(wide[0][0].right.at.x == plain[0][0].right.at.x - 1 and wide[0][0].left.at.x == plain[0][0].left.at.x + 1,
		"a stocky build's hands hang a pixel further out")
	var bust := Figure.sheet(Figure.dressed({}, {"figure": "bust"})).texture.get_image()
	_check(bust.get_data() != Figure.sheet(Figure.dressed({})).texture.get_image().get_data(), "a bust shows")


## The eat (EatArt): the food goes up to the chin and stays there while the head nods
## onto it with the eyes shut, the legs still; seen from the back the body hides it.
func _test_eat() -> void:
	var look := Figure.dressed({}, Looks.default_look())
	var eat: Array = Figure.data().works.eat.columns
	var marks: Array = Figure.anchors()
	_check(marks[0][eat[1]].right.at.y < marks[0][eat[0]].right.at.y and marks[0][eat[2]].right.at == marks[0][eat[1]].right.at
		and marks[0][eat[3]].right.at == marks[0][eat[0]].right.at, "eating, the food goes up to the chin, stays for the bite and comes down")
	_check(marks[0][eat[1]].right.front and not marks[4][eat[1]].right.front, "the food is before the face, behind the body seen from the back")
	var s := Figure.sheet(look)
	var fw := s.frame_size.x
	var fh := s.frame_size.y
	var bare := s.texture.get_image()
	var tops := []
	var whites := []
	var feet := []
	for c: int in eat:
		var frame := bare.get_region(Rect2i(c * fw, 0, fw, fh))
		tops.append(frame.get_used_rect().position.y)
		var white := 0
		for y in fh:
			for x in fw:
				white += 1 if frame.get_pixel(x, y).is_equal_approx(Color.WHITE) else 0
		whites.append(white)
		feet.append(frame.get_region(Rect2i(0, fh - 3, fw, 3)).get_data())
	_check(tops[1] == tops[0] and tops[2] == tops[0] + 1 and tops[3] == tops[0], "the bite is a nod, the head a row down and up again: %s" % [tops])
	_check(whites[0] > 0 and whites[1] > 0 and whites[2] == 0 and whites[3] == 0, "the eyes shut on the bite and while chewing: %s" % [whites])
	_check(feet[1] == feet[0] and feet[2] == feet[0] and feet[3] == feet[0], "eating, the legs do not move")
	var food := Image.create_empty(12, 12, false, Image.FORMAT_RGBA8)
	food.fill(Color(0, 0, 0, 0))
	food.fill_rect(Rect2i(1, 1, 10, 10), Color.RED)
	var fed := Figure.sheet(look, {"right": {"icon": "test:food", "picture": food, "anim": "eat"}, "active": "right"}).texture.get_image()
	var shown := 0
	var hidden := 0
	for c: int in eat:
		for row in 8:
			var r := Rect2i(c * fw, row * fh, fw, fh)
			var same: bool = fed.get_region(r).get_data() == bare.get_region(r).get_data()
			if row == 4:
				hidden += 1 if same else 0
			elif row < 3 or row > 5:
				shown += 0 if same else 1
	_check(shown == 5 * eat.size() and hidden == eat.size(), "food shows from the front and the sides, the back hides it: %d shown, %d hidden" % [shown, hidden])


func _colours_in(img: Image, keys: Dictionary, found: Dictionary) -> void:
	img = img.get_region(Rect2i(0, 0, mini(img.get_width(), COLOURS_SEEN), img.get_height()))
	img.convert(Image.FORMAT_RGBA8)
	var data := img.get_data()
	for i in range(0, data.size(), 4):
		if data[i + 3] > 0:
			var c := Color8(data[i], data[i + 1], data[i + 2])
			if keys.has(c):
				found[c] = true


## Bare hands reach (ReachArt): the body crouches in the two middle frames and the hand goes
## down with it, to a row over the ground; still crouched the arm is short again, and
## standing the hand comes up to the shoulder. The arm lies against the body all the way,
## with no outline between them, and the legs stand as they stood.
func _test_reach() -> void:
	var s := Figure.sheet(["body"])
	var img := s.texture.get_image()
	var fw := s.frame_size.x
	var fh := s.frame_size.y
	var reach: Array = Figure.data().works.reach.columns
	var anchors: Array = Figure.anchors()
	var trousers := Figure.layer("trousers")
	var mark := Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
	mark.fill(SpriteSheet.OUTLINE)
	var dark := mark.get_pixel(0, 0)
	var crouched := 0
	var reached := 0
	var apart := 0
	var stepped := 0
	for row in 8:
		var stand := Rect2i(0, row * fh, fw, fh)
		var top := img.get_region(stand).get_used_rect().position.y
		# Seen from the side the near hand hides a part of the hips when it hangs.
		var side: bool = s.directions[row] in ["e", "w"]
		var tops := []
		var hands := []
		for c: int in reach:
			var r := Rect2i(c * fw, row * fh, fw, fh)
			tops.append(img.get_region(r).get_used_rect().position.y)
			hands.append(anchors[row][c].right.at.y)
			apart += absi(_gaps(img, r, dark) - _gaps(img, stand, dark))
			if not side and trousers.get_region(r).get_data() != trousers.get_region(stand).get_data():
				stepped += 1
		crouched += 1 if tops == [top, top + 1, top + 1, top] else 0
		reached += 1 if hands[1] == fh - 2 and hands[2] == hands[1] - 1 and hands[0] < hands[2] and hands[3] < hands[0] else 0
	_check(crouched == 8, "reaching, the body crouches in the two middle frames: in %d directions of 8" % crouched)
	_check(reached == 8, "the hand goes down with the crouch to a row over the ground, back up short, then to the shoulder: in %d directions of 8" % reached)
	_check(apart == 0, "the reaching arm lies against the body, the legs alone stand apart: %d gaps more or fewer than standing" % apart)
	_check(stepped == 0, "the legs stand as they stood while a hand reaches: they differ in %d frames" % stepped)


## A thought over the head (Player.think): asked for once it plays its dots once; asked again while it goes on, to the end of
## the round. The others hear of it as a gesture (Gestures.THINK) that is shorter than a round, so they see it once too. It is
## as far over the head at any tilt of the camera, over the name of another player, and gives way to the icon of a gesture.
func _test_thought() -> void:
	var lasts := func(asked: float) -> float:
		var f = PlayerScript.new()
		f.think()
		while f.thinking() and f._tune_clock < 10.0:
			f._tune_clock += 1.0 / 60.0
			if f._tune_clock < asked:
				f.think()
		var t: float = f._tune_clock
		f.free()
		return t
	var once: float = lasts.call(0.0)
	var dots := 4.0 * PlayerScript.THOUGHT_DOT
	_check(once > dots and once < dots + 0.3, "a thought asked for once goes round once: %.2f s" % once)
	_check(lasts.call(Gestures.THINK.time + 0.1) == once, "the others, told of it once, see it once")
	_check(absf(lasts.call(once) - once - dots) < 0.05 and absf(lasts.call(3.0) - once - 2.0 * dots) < 0.05, "asked again it goes on round after round")
	var pictures: Array = PlayerScript.thought_textures()
	var drawn := pictures.map(func(t: Texture2D) -> int:
		var left := 0
		for y in t.get_height():
			for x in t.get_width():
				left += 1 if t.get_image().get_pixel(x, y).a > 0.5 else 0
		return left)
	_check(pictures.size() == 6 and pictures.all(func(t: Texture2D) -> bool: return t.get_size() == Vector2(16, 16)), "six pictures of 16 by 16 pixels")
	_check(drawn[0] > 0 and drawn[0] < drawn[1] and drawn[1] < drawn[2] and drawn[2] == drawn[3] and drawn[3] == drawn[5], "the puffs come one by one, then the cloud: %s" % [drawn])
	var paper := func(i: int) -> int: return pictures[i].get_image().get_data().count(pictures[2].get_image().get_pixel(4, 3).r8)
	_check([3, 4, 5].all(func(i: int) -> bool: return paper.call(i) == paper.call(i - 1) - 4), "then its dots, one more in each: %s" % [range(6).map(paper)])
	var f = PlayerScript.new()
	f.gesture_icon = PlayerScript.snore_letter()
	f.gesture_icon.visible = false
	f.add_child(f.gesture_icon)
	f._show_thought(Vector3.ZERO)
	_check(f.thought == null, "nothing is made before the first thought")
	f.think()
	# How far up the picture from the feet it is drawn, in pixels, at every tilt; a name, as Others puts it, as far too.
	var highs := func() -> Array:
		return [0.25, 0.5, 1.0, 1.5, 2.0].map(func(slope: float) -> int:
			PixelView.slope = slope
			if f.name_top > 0.0:
				f.name_top = PixelView.height_drawn(1.5)
			f._show_thought(Vector3(2.0, 0.0, 3.0))
			return roundi((3.0 - f.thought.position.z) * PixelView.PIXELS_PER_UNIT))
	var up := roundi(PlayerScript.HAIR + PlayerScript.THOUGHT_AT.y)
	var own: Array = highs.call()
	_check(f.thought.visible and own == [up, up, up, up, up], "it hangs over the hair at every tilt of the camera: %s" % [own])
	f.name_top = 1.0
	var others: Array = highs.call()
	_check(others == [31, 31, 31, 31, 31], "and over the name of another player: %s" % [others])
	PixelView.slope = 1.0
	f.gesture_icon.visible = true
	f._show_thought(Vector3.ZERO)
	_check(not f.thought.visible, "a gesture's icon goes before it")
	f.gesture_icon.visible = false
	f.marks_off = true
	f._show_thought(Vector3.ZERO)
	_check(not f.thought.visible, "nor does it show one hidden from the eye")
	f.marks_off = false
	f.think(0.0)
	f._show_thought(Vector3.ZERO)
	_check(f.thought.visible and is_equal_approx(f.thought.modulate.r, PlayerScript.THOUGHT_NIGHT), "at night it is dimmed")
	f.free()


# How many times the rows of frame `r` of `img` are broken: empty pixels or ones of the
# outline, `dark`, with the figure's own on both sides of them (standing, only between the
# legs).
func _gaps(img: Image, r: Rect2i, dark: Color) -> int:
	var found := 0
	for y in range(r.position.y, r.end.y):
		var last := -1
		for x in range(r.position.x, r.end.x):
			var p := img.get_pixel(x, y)
			if p.a < 0.5 or p == dark:
				continue
			if last >= 0 and x - last > 1:
				found += 1
			last = x
	return found
