extends VBoxContainer
## «Поделиться ссылкой»: a page of the running server's window (HostScreen; 2п item 4) with an invitation to it from the
## internet, as a friend will read it: the server's name, the link that opens the game in a browser (Tunnel.link), and that a
## password is asked, but not which. «Скопировать приглашение» puts it into the clipboard: a computer has no sharing of the
## system's own that a game can open, and buttons of messengers were declined by the user (2026-12-27).

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Clipboard := preload("res://src/client/common/clipboard.gd")
const Journal := preload("res://src/shared/log/journal.gd")

const WIDTH := Kit.ROW
## Seconds «Скопировано» stands on the button.
const SAID_FOR := 2.0

var _title: String
var _password: bool
var _link := ""
var _text: Label
var _copy: Button


func _init(title: String, password: bool) -> void:
	_title = title
	_password = password
	add_theme_constant_override("separation", 6)
	var well := PanelContainer.new()
	well.add_theme_stylebox_override("panel", UiStyle.well())
	add_child(well)
	_text = UiStyle.label("", UiStyle.INK)
	_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = WIDTH - 2 * UiStyle.WELL_PAD
	well.add_child(_text)
	_copy = Kit.accent_button("[copy_the_invitation]", _on_copy, WIDTH)
	add_child(_copy)
	add_child(Kit.note("[link_lives_with_the_server]", WIDTH))


## The invitation has `link` now; "" while the tunnel is down.
func show_link(link: String) -> void:
	if link == _link and _text.text != "":
		return
	_link = link
	_text.text = invitation(_title, _password, link) if link != "" else Lang.t("[tunnel_starting]")
	_copy.disabled = link == ""


func _on_copy() -> void:
	Clipboard.copy(invitation(_title, _password, _link))
	Journal.info("ui", "the invitation to the server is copied")
	_copy.text = "[copied]"
	await get_tree().create_timer(SAID_FOR).timeout
	_copy.text = "[copy_the_invitation]"


## The words for a friend, `link` last.
static func invitation(title: String, password: bool, link: String) -> String:
	var said := Lang.f("[invitation]", [title])
	if password:
		said += " " + Lang.t("[invitation_password]")
	return said + "\n" + link
