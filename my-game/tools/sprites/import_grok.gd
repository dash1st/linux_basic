extends SceneTree
## Turns AI-made sprites (Grok, on a flat magenta background) into game textures.
##
##   godot --headless --path . -s res://tools/sprites/import_grok.gd
##
## Reads every .png/.jpg in assets/sprites/grok_src/ (Godot ignores that folder) named like
## the sprite it replaces (hero_knight.jpg), keys out the background colour sampled from the
## corners (soft edge, colour spill removed), crops to the subject and scales it so its
## height is the old sprite's logical height (the cartoon SVG height / 4) x SCALE_BY_PREFIX,
## at Art.GROK_DENSITY texture pixels per logical pixel. Writes assets/sprites/grok/<name>.png.

const SRC := "res://assets/sprites/grok_src"
const OUT := "res://assets/sprites/grok"
## Keying, glow handling and sprite sizes live in sprite_tools.gd.
const Tools := preload("res://tools/sprites/sprite_tools.gd")


func _initialize() -> void:
	var dir := DirAccess.open(SRC)
	if dir == null:
		push_error("no folder " + SRC)
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var count: int = 0
	for file: String in dir.get_files():
		var ext: String = file.get_extension().to_lower()
		if ext != "png" and ext != "jpg" and ext != "jpeg":
			continue
		var name: String = file.get_basename()
		var height: float = Tools.logical_height(name)
		if height <= 0.0:
			print("skip ", file, ": no cartoon sprite of that name to size it by")
			continue
		var image := Image.load_from_file(ProjectSettings.globalize_path(SRC.path_join(file)))
		image.convert(Image.FORMAT_RGBA8)
		Tools.key(image, Tools.is_glow(name))
		var used: Rect2i = image.get_used_rect()
		if used.size.x <= 0:
			print("skip ", file, ": nothing left after keying")
			continue
		image = image.get_region(used)
		var target_h: int = roundi(height * Art.GROK_DENSITY)
		var target_w: int = maxi(roundi(used.size.x * float(target_h) / used.size.y), 1)
		image.resize(target_w, target_h, Image.INTERPOLATE_LANCZOS)
		image.save_png(ProjectSettings.globalize_path(OUT.path_join(name + ".png")))
		print("ok ", name, " ", target_w, "x", target_h)
		count += 1
	print(count, " sprites -> ", OUT)
	quit()
