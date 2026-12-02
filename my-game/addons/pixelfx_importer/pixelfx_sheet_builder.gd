@tool
class_name PixelfxSheetBuilder
extends RefCounted
## Turns a pixelfx sprite sheet (PNG + Aseprite-style JSON from `tools/pixelfx-export.sh`) into a
## SpriteFrames resource saved beside it as `<name>.frames.tres`, with one animation named "default".
## The effect's pivot, frame size and loop flag are stored as metadata on the SpriteFrames
## (`pixelfx_pivot`, `pixelfx_frame_size`, `pixelfx_id`) so PixelfxEffect can place it.

## Folder scanned by import_all(): one sub-folder per effect.
const VFX_ROOT := "res://assets/vfx"


## Builds every `*.json` sheet under VFX_ROOT. Returns the saved .tres paths.
static func import_all() -> PackedStringArray:
	var saved := PackedStringArray()
	var dir := DirAccess.open(VFX_ROOT)
	if dir == null:
		push_warning("pixelfx: %s does not exist" % VFX_ROOT)
		return saved
	for sub: String in dir.get_directories():
		var folder: String = VFX_ROOT.path_join(sub)
		for file: String in DirAccess.get_files_at(folder):
			if file.get_extension() == "json":
				var out: String = build(folder.path_join(file))
				if out != "":
					saved.append(out)
	return saved


## Builds one sheet from its JSON path. Returns the saved .tres path, or "" on failure.
static func build(json_path: String) -> String:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(json_path))
	if not parsed is Dictionary or not parsed.has("frames") or not parsed.has("meta"):
		push_error("pixelfx: %s is not a pixelfx sheet" % json_path)
		return ""
	var sheet: Dictionary = parsed
	var meta: Dictionary = sheet["meta"]
	var info: Dictionary = meta.get("pixelfx", {})
	var png_path: String = json_path.get_base_dir().path_join(String(meta["image"]))
	var texture: Texture2D = load(png_path)
	if texture == null:
		push_error("pixelfx: cannot load %s (run --import first)" % png_path)
		return ""

	var frames := SpriteFrames.new()
	var anim := &"default"
	frames.set_animation_speed(anim, float(info.get("fps", 30)))
	frames.set_animation_loop(anim, bool(info.get("loop", false)))
	for entry: Dictionary in sheet["frames"]:
		var rect: Dictionary = entry["frame"]
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(rect["x"], rect["y"], rect["w"], rect["h"])
		frames.add_frame(anim, atlas)

	var size: Array = info.get("frameSize", [0, 0])
	var pivot: Array = info.get("pivot", [size[0] / 2, size[1] / 2])
	frames.set_meta(&"pixelfx_id", String(info.get("id", "")))
	frames.set_meta(&"pixelfx_frame_size", Vector2(size[0], size[1]))
	frames.set_meta(&"pixelfx_pivot", Vector2(pivot[0], pivot[1]))

	var out: String = json_path.get_basename() + ".frames.tres"
	var err: Error = ResourceSaver.save(frames, out)
	if err != OK:
		push_error("pixelfx: saving %s failed (%s)" % [out, error_string(err)])
		return ""
	print("pixelfx: %s -> %s (%d frames)" % [json_path, out, frames.get_frame_count(anim)])
	return out
