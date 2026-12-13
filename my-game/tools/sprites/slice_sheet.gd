extends SceneTree
## Cuts a sprite sheet made by an image AI (many subjects on one flat background, maybe with
## name labels) into one image per subject, for tools/sprites/import_grok.gd.
##
##   godot --headless --path . -s res://tools/sprites/slice_sheet.gd -- <sheet.png> [names.txt]
##
## Finds the blobs that differ from the background colour (sampled from the corners), joins
## blobs closer than JOIN px, and drops label text (short, wide, mostly white blobs). Without
## names.txt it prints every blob box in reading order (rows, then left to right) so the
## names can be written; with names.txt (one name per blob in that order, "-" to skip) it
## saves each blob, with a margin of the original background, as
## assets/sprites/grok_src/<name>.png.

const OUT := "res://assets/sprites/grok_src"
## Colour distance from the background that counts as subject.
const SOLID := 0.3
## Blobs whose boxes are this close (px) are one subject.
const JOIN := 2
## Background margin kept around each saved subject (px).
const MARGIN := 8
## Blobs smaller than this many pixels on both sides are noise (sparkles).
const MIN_SIDE := 14

var _key := Color(0, 0, 0)


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var sheet := Image.load_from_file(args[0])
	sheet.convert(Image.FORMAT_RGBA8)
	var boxes: Array[Rect2i] = _blobs(sheet)
	if args.size() < 2:
		for i: int in boxes.size():
			print("%d %s" % [i, boxes[i]])
		quit()
		return
	var names: PackedStringArray = FileAccess.get_file_as_string(args[1]).split("\n", false)
	if names.size() != boxes.size():
		push_error("%d names for %d blobs" % [names.size(), boxes.size()])
		quit(1)
		return
	var full := Rect2i(Vector2i.ZERO, sheet.get_size())
	for i: int in boxes.size():
		var name: String = names[i].strip_edges()
		if name == "-" or name == "":
			continue
		var cut: Rect2i = boxes[i].grow(MARGIN).intersection(full)
		var piece: Image = sheet.get_region(cut)
		# The margin is pure background, so stray label letters or a neighbour never come along
		# (and import_grok reads the right background colour from the corners).
		var inner := Rect2i(boxes[i].position - cut.position, boxes[i].size)
		for y: int in piece.get_height():
			for x: int in piece.get_width():
				if not inner.has_point(Vector2i(x, y)):
					piece.set_pixel(x, y, _key)
		piece.save_png(ProjectSettings.globalize_path(OUT.path_join(name + ".png")))
		print("ok ", name, " ", cut.size)
	quit()


## Subject boxes in reading order (label text removed).
func _blobs(image: Image) -> Array[Rect2i]:
	var w: int = image.get_width()
	var h: int = image.get_height()
	var key := Color(0, 0, 0)
	for corner: Vector2i in [Vector2i(2, 2), Vector2i(w - 3, 2), Vector2i(2, h - 3), Vector2i(w - 3, h - 3)]:
		key += image.get_pixelv(corner) * 0.25
	key.a = 1.0
	_key = key
	var solid := PackedByteArray()
	solid.resize(w * h)
	for y: int in h:
		for x: int in w:
			var c: Color = image.get_pixel(x, y)
			solid[y * w + x] = 1 if Vector3(c.r - key.r, c.g - key.g, c.b - key.b).length() > SOLID else 0
	var seen := PackedByteArray()
	seen.resize(w * h)
	var raw: Array[Rect2i] = []
	var whites: Array[float] = []
	for start: int in w * h:
		if solid[start] == 0 or seen[start] == 1:
			continue
		var stack: PackedInt32Array = [start]
		seen[start] = 1
		var lo := Vector2i(start % w, start / w)
		var hi := lo
		var count: int = 0
		var white: int = 0
		while not stack.is_empty():
			var at: int = stack[stack.size() - 1]
			stack.resize(stack.size() - 1)
			var p := Vector2i(at % w, at / w)
			lo = Vector2i(mini(lo.x, p.x), mini(lo.y, p.y))
			hi = Vector2i(maxi(hi.x, p.x), maxi(hi.y, p.y))
			count += 1
			var c: Color = image.get_pixel(p.x, p.y)
			if c.r > 0.85 and c.g > 0.85 and c.b > 0.85:
				white += 1
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = p + d
				if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h:
					continue
				var qi: int = q.y * w + q.x
				if solid[qi] == 1 and seen[qi] == 0:
					seen[qi] = 1
					stack.append(qi)
		raw.append(Rect2i(lo, hi - lo + Vector2i.ONE))
		whites.append(float(white) / count)
	# Label text: short rows of mostly white letters.
	var kept: Array[Rect2i] = []
	for i: int in raw.size():
		var box: Rect2i = raw[i]
		var is_text: bool = box.size.y <= 26 and (whites[i] > 0.25 or box.size.x >= box.size.y * 1.5)
		if not is_text:
			kept.append(box)
	# Join nearby blobs (detached parts of one subject), repeat until stable.
	var merged := true
	while merged:
		merged = false
		for i: int in kept.size():
			for j: int in range(i + 1, kept.size()):
				if kept[i].grow(JOIN).intersects(kept[j]):
					kept[i] = kept[i].merge(kept[j])
					kept.remove_at(j)
					merged = true
					break
			if merged:
				break
	var boxes: Array[Rect2i] = []
	for box: Rect2i in kept:
		if box.size.x < MIN_SIDE and box.size.y < MIN_SIDE:
			continue
		# Two touching icons stacked in a grid column come out as one tall box: split it.
		if box.size.y > box.size.x * 1.8:
			var half: int = box.size.y / 2
			boxes.append(Rect2i(box.position, Vector2i(box.size.x, half)))
			boxes.append(Rect2i(box.position + Vector2i(0, half), Vector2i(box.size.x, box.size.y - half)))
		else:
			boxes.append(box)
	# Reading order: group into rows by vertical overlap of centres, then left to right.
	boxes.sort_custom(func(a: Rect2i, b: Rect2i) -> bool:
		var ay: float = a.get_center().y
		var by: float = b.get_center().y
		if absf(ay - by) > 40.0:
			return ay < by
		return a.position.x < b.position.x)
	return boxes
