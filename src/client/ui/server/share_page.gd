extends VBoxContainer
## «Поделиться ссылкой»: a page of the running server's window (HostScreen; 2п item 4) with an invitation to it from the
## internet, as a friend will read it: the server's name, the link that opens the game in a browser (Tunnel.link), and that a
## password is asked, but not which. With `home` (the Android app) it is into the home network, by the address. «Скопировать
## приглашение» puts it into the clipboard, «Отправить» hands it to the device's own sharing (Share), as «Поделиться» of the
## analytics does, where there is one: a computer has none that a game can open. Buttons of messengers were declined by the
## user (2026-12-27).

const UiStyle := preload("res://src/client/common/ui_style.gd")
const Kit := preload("res://src/client/ui/kit/kit.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const Clipboard := preload("res://src/client/common/clipboard.gd")
const Share := preload("res://src/client/common/share.gd")
const Journal := preload("res://src/shared/log/journal.gd")

const WIDTH := Kit.ROW
## Seconds «Скопировано» stands on the button.
const SAID_FOR := 2.0

var _title: String
var _password: bool
var _home: bool
var _link := ""
var _text: Label
var _copy: Button
var _send: Button


func _init(title: String, password: bool, home := false) -> void:
	_home = home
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
	_send = Kit.button("[send_the_invitation]", func() -> void: Share.text(_words()), WIDTH)
	_send.visible = Share.available()
	add_child(_send)
	if not home:
		add_child(Kit.note("[link_lives_with_the_server]", WIDTH))


## The invitation has `link` now; "" while the tunnel is down.
func show_link(link: String) -> void:
	if link == _link and _text.text != "":
		return
	_link = link
	_text.text = _words() if link != "" else Lang.t("[tunnel_starting]")
	_copy.disabled = link == ""
	_send.disabled = link == ""


func _on_copy() -> void:
	Clipboard.copy(_words())
	Journal.info("ui", "the invitation to the server is copied")
	_copy.text = "[copied]"
	await get_tree().create_timer(SAID_FOR).timeout
	_copy.text = "[copy_the_invitation]"


func _words() -> String:
	return invitation(_title, _password, _link, _home)


## The words for a friend, `link` last; with `home` it is an address in the home network, which no page opens: it is typed in
## «Присоединиться».
static func invitation(title: String, password: bool, link: String, home := false) -> String:
	var said := Lang.f("[invitation_home]" if home else "[invitation]", [title])
	if password:
		said += " " + Lang.t("[invitation_password]")
	return said + "\n" + link
