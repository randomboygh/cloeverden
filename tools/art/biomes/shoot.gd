extends "res://tools/shot.gd"
## Shoots the land of the biomes for the page «Start» of «New world», the player and the interface hidden; pictures.py runs it,
## a world at a time (a run of shot.gd plays one), and makes the bundles' pictures of its shots:
##     … --script res://tools/art/biomes/shoot.gd -- <dir> --shots res://tools/art/biomes/shoot.gd <biome> ...
## The land round a spot is built at once and only the last frames of a shot are drawn: 4 biomes take half a minute.

const SPOTS := "res://tools/art/biomes/spots.json"
## The settings of the worlds the spots are in, those of a new world of 2026-12-22: other settings lay out other land.
const SETTINGS := {"size": 1, "water": 1, "mountains": 1, "rivers": 1, "biomes": 1, "caves": 0, "relief": 1, "climate": 1,
	"cave_shape": 2, "landscape": 1, "slopes": 1, "shores": 1, "hillsides": 1, "edges": 1, "grounds": 1, "islands": 1, "banks": 1,
	"swamps": 1, "drylands": 1, "springs": 1}
## A clear summer morning.
const SHOT := {"time": 0.42, "season": 1, "weather": "clear", "clouds": 0.0, "rays": false, "fog": false, "hud": false, "xray": false}

## A shot a biome of spots.json: [the world's seed, the cell x, z (none: the world's start)].
static var SHOTS := _shots()


static func _shots() -> Dictionary:
	var spots: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SPOTS))
	var out := {}
	for biome: String in spots:
		var spot: Array = spots[biome]
		out[biome] = SHOT.merged({"world": [int(spot[0]), SETTINGS]})
		if spot.size() > 1:
			out[biome].at = [int(spot[1]), int(spot[2])]
	return out


func _settle(shot: Dictionary) -> void:
	RenderingServer.render_loop_enabled = false
	main.player.visible = false
	main.chunks.build_around()
	for key: Vector2i in main.chunks.dirty_chunks.keys():
		main.chunks.build_chunk(key)
	while not main.chunks.paint_queue.is_empty():
		main.chunks._paint(main.chunks._next_paint())
	await super(shot)


func _take_pictures(shot_name: String, _shot: Dictionary) -> void:
	main.player.visible = false
	main.hud.visible = false
	for i in 900:
		if main.chunks.left_to_build() == 0:
			break
		await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join(shot_name + ".png"))
	print("shot ", shot_name)
