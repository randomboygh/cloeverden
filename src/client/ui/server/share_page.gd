extends VBoxContainer
## «Поделиться ссылкой»: a page of the running server's window (HostScreen; 2п item 4) with an invitation to it from the
## internet, as a friend will read it: the server's name, the link that opens the game in a browser (Tunnel.link), and that a
## password is asked, but not which. A computer has no sharing of the system's own that a game can open, so the invitation
## goes on by a page of Telegram or WhatsApp or by a letter, opened by the system, or by the clipboard. Nothing is sent
## before the host picks to whom there.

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
var _buttons: Array[Button] = []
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
	_copy = _button("[copy_the_invitation]", _on_copy, true)
	for way: Array in [["[send_by_telegram]", "telegram"], ["[send_by_whatsapp]", "whatsapp"], ["[send_by_mail]", "mail"]]:
		_button(way[0], func() -> void:
			OS.shell_open(address(way[1], _title, _password, _link)))
	add_child(Kit.note("[link_lives_with_the_server]", WIDTH))


func _button(text: String, action: Callable, accent := false) -> Button:
	var b: Button = (Kit.accent_button if accent else Kit.button).call(text, action, WIDTH)
	add_child(b)
	_buttons.append(b)
	return b


## The invitation has `link` now; "" while the tunnel is down.
func show_link(link: String) -> void:
	if link == _link and _text.text != "":
		return
	_link = link
	_text.text = invitation(_title, _password, link) if link != "" else Lang.t("[tunnel_starting]")
	for b in _buttons:
		b.disabled = link == ""


func _on_copy() -> void:
	Clipboard.copy(invitation(_title, _password, _link))
	Journal.info("ui", "the invitation to the server is copied")
	_copy.text = "[copied]"
	await get_tree().create_timer(SAID_FOR).timeout
	_copy.text = "[copy_the_invitation]"


## The words for a friend, `link` last or, for a page that takes the link apart, left out ("").
static func invitation(title: String, password: bool, link: String) -> String:
	var said := Lang.f("[invitation]", [title])
	if password:
		said += " " + Lang.t("[invitation_password]")
	return said + ("\n" + link if link != "" else "")


## The address the system opens to send the invitation by `way`: "telegram", "whatsapp" or "mail".
static func address(way: String, title: String, password: bool, link: String) -> String:
	match way:
		"telegram":
			return "https://t.me/share/url?url=%s&text=%s" % [link.uri_encode(), invitation(title, password, "").uri_encode()]
		"whatsapp":
			return "https://wa.me/?text=" + invitation(title, password, link).uri_encode()
	return "mailto:?subject=%s&body=%s" % [("Cloeverden: " + title).uri_encode(), invitation(title, password, link).uri_encode()]
