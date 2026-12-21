extends SceneTree
func _init():
	load("res://src/shared/content/content.gd").test_mods = true
	var t = load("res://tests/unit/generation_test.gd").new()
	t._test_demo_world()
	print("checks ", t.checks, " failures ", t.failures)
	quit()
