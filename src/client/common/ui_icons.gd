extends RefCounted
## The drawings of the icons the menu's own scene draws (start.gd), the first part of UiStyle (ui_style.gd extends this and
## draws them: `UiStyle.icon(name)`). Data only. The menu compiles all of this file before it is up (`START_LINES` in
## ui_test): every other icon, a new one too, goes into ui_icons_later.gd.

## Icons, one character per pixel (see PALETTE; "." is transparent). An icon is cut to
## its drawn pixels and made even across and down (see _even), so a button centres
## what is drawn.
const ICONS := {
	# An arrow drawn as those of the other table (`prev`).
	"next": [
		"ww....",
		".ww...",
		"..ww..",
		"...ww.",
		"....ww",
		"....ww",
		"...ww.",
		"..ww..",
		".ww...",
		"ww....",
	],
	"close": [
		"ww....ww",
		"www..www",
		".wwwwww.",
		"..wwww..",
		"..wwww..",
		".wwwwww.",
		"www..www",
		"ww....ww",
	],
}
