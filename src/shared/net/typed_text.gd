extends RefCounted
## Text a player typed or pasted, made safe (Protocol.clean_text, which loads this as it is first asked: the menu's own scene
## compiles without it).

## Marks over and under a letter kept one after another by `clean` (written languages need three at most): a heap of them
## on one letter covers the lines round it.
const MARKS_MOST := 4


## Text a player typed (a name, a line of chat, a team's name), made safe to show and to
## log: control characters (a new line too) and every kind of space become spaces, the marks that turn text
## around or hide it and the letters drawn as nothing go (_unseen: a name of them alone would be no name), runs of
## spaces are one, no more than MARKS_MOST marks on a letter, the ends trimmed, at most `most` letters.
static func clean(text: String, most: int) -> String:
	var src := text.left(most * 4)
	var out := ""
	var space := false
	var marks := 0
	for i in src.length():
		var c := src.unicode_at(i)
		if _is_space(c):
			space = true
			continue
		if c >= 0xAD and _unseen(c):
			continue
		if _is_mark(c):
			# A mark has to stand on a letter.
			marks += 1
			if marks > MARKS_MOST or out == "" or space:
				continue
		else:
			marks = 0
		if space and out != "":
			out += " "
		space = false
		out += char(c)
	return out.left(most)


## Whether character `c` shows as an empty place: a control character, a space of any width, a letter drawn blank.
static func _is_space(c: int) -> bool:
	return c <= 32 or (c >= 0x7F and c <= 0xA0) or c >= 0x1680 and (c == 0x1680 or (c >= 0x2000 and c <= 0x200A)
		or c == 0x2028 or c == 0x2029 or c == 0x202F or c == 0x205F or c == 0x2800 or c == 0x3000)


## Whether character `c` shows as nothing at all, or turns the text round it: joiners, direction marks, fillers, tags,
## codes that are no character.
static func _unseen(c: int) -> bool:
	return c == 0xAD or c == 0x34F or c == 0x61C or c == 0x115F or c == 0x1160 or c == 0x17B4 or c == 0x17B5 \
		or (c >= 0x180B and c <= 0x180F) or (c >= 0x200B and c <= 0x200F) or (c >= 0x202A and c <= 0x202E) \
		or (c >= 0x2060 and c <= 0x206F) or c == 0x3164 or (c >= 0xD800 and c <= 0xDFFF) or (c >= 0xFDD0 and c <= 0xFDEF) \
		or c == 0xFEFF or c == 0xFFA0 or (c >= 0xFFF0 and c <= 0xFFFB) or (c & 0xFFFE) == 0xFFFE or c >= 0xE0000


## Whether character `c` is a mark put on the letter before it (the accents of every script, a picture's variant).
static func _is_mark(c: int) -> bool:
	return c >= 0x300 and (c <= 0x36F or (c >= 0x483 and c <= 0x489) or (c >= 0x1AB0 and c <= 0x1AFF)
		or (c >= 0x1DC0 and c <= 0x1DFF) or (c >= 0x20D0 and c <= 0x20FF) or (c >= 0xFE00 and c <= 0xFE0F)
		or (c >= 0xFE20 and c <= 0xFE2F))
