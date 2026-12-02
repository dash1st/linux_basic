@tool
extends EditorPlugin
## Editor menu: Project > Tools > "pixelfx: Import sprite sheets" rebuilds every sheet under
## res://assets/vfx into SpriteFrames (.frames.tres). Render sheets first with tools/pixelfx-export.sh.

const MENU_ITEM := "pixelfx: Import sprite sheets"


func _enter_tree() -> void:
	add_tool_menu_item(MENU_ITEM, _on_import_pressed)


func _exit_tree() -> void:
	remove_tool_menu_item(MENU_ITEM)


func _on_import_pressed() -> void:
	var saved: PackedStringArray = PixelfxSheetBuilder.import_all()
	EditorInterface.get_resource_filesystem().scan()
	print("pixelfx: %d sheet(s) imported" % saved.size())
