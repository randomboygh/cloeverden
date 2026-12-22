extends RefCounted
## The server's message of the day: the host's own words to everyone who comes in (Config.motd, set in the
## server's window, in `server.cfg` or by the command `motd`), told to the players by Protocol.MOTD. A player
## reads it from someone else's server, so both sides make it safe by `clean`: plain words in a few lines,
## no links, nothing the game would take for a text of its own.

const Protocol := preload("res://src/shared/net/protocol.gd")
const Lang := preload("res://src/shared/content/lang.gd")

## Letters and lines at most.
const MOST := 300
const LINES := 8
## What stands where a link was.
const CUT := "…"
## An address of a page: with `://`, `www.`, a name with a path after it, or a bare name of a usual ending.
const LINK := "(?i)[a-z][a-z0-9+.\\-]*://\\S*|\\bwww\\.\\S+|(?:[a-z0-9\\-]+\\.)+[a-z]{2,}(?::[0-9]+)?/\\S*" \
	+ "|(?<![a-z0-9@._\\-])(?:[a-z0-9\\-]+\\.)+(?:com|net|org|info|biz|ru|su|ua|by|kz|eu|de|uk|io|gg|me|co|cc|tv|to|ly" \
	+ "|app|dev|xyz|site|online|store|shop|club|link|page|space|live|pro|top|fun|games?|wiki|cloud)(?![a-z0-9_\\-])"

static var _link: RegEx


## `text` as a message of the day: each line made safe as a chat line is (Protocol.clean_text), links cut out
## (CUT), a line that is a key of the game's texts (`[bag_is_full]`) without its brackets, no more than one empty
## line between two others; what is past LINES goes on in the last one, past MOST letters is cut.
static func clean(text: String) -> String:
	var out := PackedStringArray()
	var all := text.left(MOST * 8).replace("\r\n", "\n")
	for mark in ["\r", "\u2028", "\u2029"]:
		all = all.replace(mark, "\n")
	for raw in all.split("\n"):
		var line := _plain(Protocol.clean_text(_regex().sub(Protocol.clean_text(raw, MOST * 8), CUT, true), MOST))
		if line == "" and (out.is_empty() or out[-1] == ""):
			continue
		if out.size() < LINES:
			out.append(line)
		elif line != "":
			out[-1] = (out[-1] + " " + line).strip_edges()
	var lines := "\n".join(out).left(MOST).strip_edges().split("\n")
	for i in lines.size():
		lines[i] = _plain(lines[i])
	return "\n".join(lines)


## The message of a command or an argument, where a new line cannot be typed: `\n` in it is one.
static func typed(text: String) -> String:
	return clean(text.replace("\\n", "\n"))


## The message `text` (cleaned) on one line, for the chat.
static func one_line(text: String) -> String:
	return Protocol.clean_text(text, MOST)


## Whether `text` has a link in it, which `clean` would cut out (the host's window says so).
static func has_link(text: String) -> bool:
	return _regex().search(text) != null


static func _plain(line: String) -> String:
	while Lang.is_key(line):
		line = line.substr(1, line.length() - 2)
	return line


static func _regex() -> RegEx:
	if _link == null:
		_link = RegEx.create_from_string(LINK)
	return _link
