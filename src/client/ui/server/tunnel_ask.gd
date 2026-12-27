extends "res://src/client/ui/kit/window.gd"
## «Нужна программа cloudflared»: a server with «Доступ из интернета» is about to start on a computer that has none
## (HostScreen._start, LocalHost.tunnel_asks; 2п item 4). Says what it is, where it comes from and how large it is, and asks:
## «Скачать и запустить» `answered(true)` (the server downloads it, TunnelFetch), «Запустить без интернета»
## `answered(false)`, «Отмена» or Escape `cancelled`.

const ROW_H := 34

signal answered(fetch: bool)
signal cancelled


func _ready() -> void:
	closes = false
	build("[tunnel_ask_title]", 8, Kit.WIDTH)
	box.add_child(Kit.note("[tunnel_ask_text]", 0.0, UiStyle.INK))
	box.add_child(Kit.note("[tunnel_ask_terms]"))
	box.add_child(Kit.gap(2))
	box.add_child(Kit.accent_button("[tunnel_get_and_start]", answered.emit.bind(true), 0, ROW_H))
	box.add_child(Kit.button("[start_without_internet]", answered.emit.bind(false), 0, ROW_H))
	box.add_child(Kit.button("[cancel]", back, 0, ROW_H))
	show_fitted()


func back() -> void:
	cancelled.emit()
