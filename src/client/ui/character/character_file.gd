extends RefCounted
## A character of the player's as a file for another device of theirs («Сохранить персонажа», SaveCharacter; «Загрузить…» of any
## window takes it, LoadFile): a zip with the note of what it is (SavesFile.MANIFEST) and CHARACTER, its code with the moves to
## it, its name and looks (PlayerCode.given). Whoever has the file plays as them, as whoever has the code. All static.

const Protocol := preload("res://src/shared/net/protocol.gd")
const PlayerCode := preload("res://src/client/net/player_code.gd")
const SavesFile := preload("res://src/client/ui/settings/saves_file.gd")

## What the note says of it, its file in the zip and how large that is at most.
const KIND := "character"
const CHARACTER := "character.json"
const MOST := 1 << 16


## Packs character `i` (PlayerCode.given) into the zip at `to`; whether it is done.
static func pack(i: int, to := SavesFile.PACKED) -> bool:
	var who := PlayerCode.given(i)
	var zip := ZIPPacker.new()
	if who.is_empty() or zip.open(to) != OK:
		return false
	var note := {"kind": KIND, "game": Protocol.game_name(), "version": Protocol.build_version()}
	var ok := true
	for file: Array in [[SavesFile.MANIFEST, note], [CHARACTER, who]]:
		ok = zip.start_file(file[0]) == OK and zip.write_file(JSON.stringify(file[1]).to_utf8_buffer()) == OK and zip.close_file() == OK and ok
	return zip.close() == OK and ok


## The character of the zip at `from` (for PlayerCode.take_given), {} where there is none that can be read.
static func read(from := SavesFile.COPY) -> Dictionary:
	var zip := ZIPReader.new()
	if zip.open(from) != OK:
		return {}
	var size: int = SavesFile.ModZip.sizes_at(from).get(CHARACTER, -1)
	var json := JSON.new()
	var ok := size > 0 and size <= MOST and json.parse(zip.read_file(CHARACTER).get_string_from_utf8()) == OK
	zip.close()
	return json.data if ok and json.data is Dictionary else {}


## What the file of the character called `name` is called: letters and digits of any language of it.
static func file_name(name: String) -> String:
	var plain := ""
	for c in name.to_lower():
		plain += c if c.to_upper() != c or c.is_valid_int() else "-"
	while "--" in plain:
		plain = plain.replace("--", "-")
	plain = plain.trim_prefix("-").trim_suffix("-")
	return "%s-%s.zip" % [Protocol.game_name().to_lower().replace(" ", "-"), plain if plain != "" else KIND]
