extends SceneTree
## Headless entry point: rebuilds every pixelfx sheet under res://assets/vfx into SpriteFrames.
##   godot --headless --path . --import
##   godot --headless --path . -s res://addons/pixelfx_importer/import_all.gd


func _initialize() -> void:
	var saved: PackedStringArray = PixelfxSheetBuilder.import_all()
	print("pixelfx: %d sheet(s) imported" % saved.size())
	quit(0 if saved.size() > 0 else 1)
