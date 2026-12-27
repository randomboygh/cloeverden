extends RefCounted
## The drawings of the icons the menu's own scene draws (start.gd), the first part of UiStyle (ui_style.gd extends this and
## draws them: `UiStyle.icon(name)`). Data only. The menu compiles all of this file before it is up (`START_LINES` in
## ui_test): every other icon, a new one too, goes into ui_icons_later.gd.

## Icons, one character per pixel (see PALETTE; "." is transparent), all in one look: 12 by 12 (UiStyle.ICON_SIDE), cream
## with an amber part, lit from the upper left, so the right and the lower edges take the shade (`m` of `w`, `o` of `a`).
## One of another size (an arrow in a line, what is drawn for paper) is cut to its drawn pixels and made even (see _even).
const ICONS := {
	# An arrow drawn as those of the other table (`prev`).
	"next": [
		"ww....",
		".mw...",
		"..mw..",
		"...mw.",
		"....ww",
		"....wm",
		"...wm.",
		"..wm..",
		".wm...",
		"wm....",
	],
	"close": [
		"............",
		".ww......ww.",
		".mww....wwm.",
		"..mww..wwm..",
		"...mwwwwm...",
		"....wwww....",
		"....wwww....",
		"...wwmmww...",
		"..wwm..mww..",
		".wwm....mww.",
		".mm......mm.",
		"............",
	],
}
