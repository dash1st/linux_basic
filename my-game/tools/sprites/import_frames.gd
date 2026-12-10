extends SceneTree
## Turns an AI-made animation sheet (one character drawn N times on a flat background,
## e.g. a 4-frame walk cycle from Gemini) into N game frames that line up.
##
##   godot --headless --path . -s res://tools/sprites/import_frames.gd -- <sheet.png> <name> <count> [skip]
##
## [skip]: for a sheet of several characters (one row each), the figures to pass over in
## reading order first (row 2 of 4-frame rows: skip 4).
##
## Keys the background out (sprite_tools.gd), finds the <count> biggest figures in reading
## order (rows, then left to right), scales them all by one factor so their median height is
## the sprite's logical height (as import_grok.gd sizes <name>) at Art.GROK_DENSITY, and puts
## each on a canvas of one shared size with its feet on the bottom edge and its body's centre
## of mass in the middle, so the frames do not jump when they cycle.
## Writes assets/sprites/grok/<name>_0.png ... <name>_<count-1>.png.

const OUT := "res://assets/sprites/grok"
const Tools := preload("res://tools/sprites/sprite_tools.gd")
## Figures whose boxes are this close (px, on the sheet) are one figure (a detached weapon).
const JOIN := 10
## Alpha above which a pixel counts as part of a figure.
const SOLID_ALPHA := 0.5

## Blob id per sheet pixel (-1 = background), filled by _figures.
var _labels := PackedInt32Array()
var _width: int = 0


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() < 3:
		push_error("usage: -- <sheet.png> <name> <count>")
		quit(1)
		return
	var name: String = args[1]
	var count: int = args[2].to_int()
	var height: float = Tools.logical_height(name)
	if height <= 0.0:
		push_error("no size known for " + name)
		quit(1)
		return
	var sheet := Image.load_from_file(args[0])
	sheet.convert(Image.FORMAT_RGBA8)
	_clear_key_tints(sheet)
	Tools.key(sheet, Tools.is_glow(name))
	var figures: Array[Dictionary] = _figures(sheet)
	if figures.size() < count:
		push_error("found %d figures, need %d" % [figures.size(), count])
		quit(1)
		return
	var skip: int = args[3].to_int() if args.size() > 3 else 0
	if figures.size() < count + skip:
		push_error("found %d figures, need %d" % [figures.size(), count + skip])
		quit(1)
		return
	# One character per sheet: its <count> biggest blobs. Rows of several (skip given):
	# every figure, in reading order, since a row of small characters must not lose out.
	if args.size() <= 3:
		figures.resize(count)
	figures.sort_custom(func(fa: Dictionary, fb: Dictionary) -> bool:
		var a: Rect2i = fa.box
		var b: Rect2i = fb.box
		if absf(a.get_center().y - b.get_center().y) > minf(a.size.y, b.size.y) * 0.5:
			return a.get_center().y < b.get_center().y
		return a.position.x < b.position.x)
	figures = figures.slice(skip, skip + count)
	var heights: Array[int] = []
	for figure: Dictionary in figures:
		heights.append((figure.box as Rect2i).size.y)
	heights.sort()
	var scale: float = height * Art.GROK_DENSITY / float(heights[heights.size() / 2])
	var frames: Array[Image] = []
	var centres: Array[float] = []
	var half_w: float = 0.0
	var canvas_h: int = 0
	for figure: Dictionary in figures:
		var box: Rect2i = figure.box
		var image: Image = _cut(sheet, figure)
		image.resize(maxi(roundi(box.size.x * scale), 1), maxi(roundi(box.size.y * scale), 1),
			Image.INTERPOLATE_LANCZOS)
		var centre: float = _mass_centre_x(image)
		frames.append(image)
		centres.append(centre)
		half_w = maxf(half_w, maxf(centre, image.get_width() - centre))
		canvas_h = maxi(canvas_h, image.get_height())
	var canvas_w: int = ceili(half_w * 2.0)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for i: int in frames.size():
		var canvas := Image.create(canvas_w, canvas_h, false, Image.FORMAT_RGBA8)
		var at := Vector2i(roundi(canvas_w * 0.5 - centres[i]), canvas_h - frames[i].get_height())
		canvas.blit_rect(frames[i], Rect2i(Vector2i.ZERO, frames[i].get_size()), at)
		canvas.save_png(ProjectSettings.globalize_path(OUT.path_join("%s_%d.png" % [name, i])))
	print("ok %s x%d %dx%d" % [name, count, canvas_w, canvas_h])
	quit()


## The figures on the keyed [param image], biggest first: each a Dictionary with "box"
## (Rect2i) and "parts" (the blob ids in _labels that belong to it). Small bits within
## JOIN px of a figure join it; neighbouring figures never merge.
func _figures(image: Image) -> Array[Dictionary]:
	var w: int = image.get_width()
	var h: int = image.get_height()
	_width = w
	_labels = PackedInt32Array()
	_labels.resize(w * h)
	_labels.fill(-1)
	var blobs: Array[Rect2i] = []
	for start: int in w * h:
		if _labels[start] != -1 or image.get_pixel(start % w, start / w).a <= SOLID_ALPHA:
			continue
		var id: int = blobs.size()
		var stack: PackedInt32Array = [start]
		_labels[start] = id
		var lo := Vector2i(start % w, start / w)
		var hi := lo
		while not stack.is_empty():
			var at: int = stack[stack.size() - 1]
			stack.resize(stack.size() - 1)
			var p := Vector2i(at % w, at / w)
			lo = Vector2i(mini(lo.x, p.x), mini(lo.y, p.y))
			hi = Vector2i(maxi(hi.x, p.x), maxi(hi.y, p.y))
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = p + d
				if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h:
					continue
				var qi: int = q.y * w + q.x
				if _labels[qi] == -1 and image.get_pixel(q.x, q.y).a > SOLID_ALPHA:
					_labels[qi] = id
					stack.append(qi)
		blobs.append(Rect2i(lo, hi - lo + Vector2i.ONE))
	var order: Array = range(blobs.size())
	order.sort_custom(func(a: int, b: int) -> bool: return blobs[a].get_area() > blobs[b].get_area())
	var figures: Array[Dictionary] = []
	if order.is_empty():
		return figures
	var biggest: int = blobs[order[0]].get_area()
	for id: int in order:
		if blobs[id].get_area() * 8 >= biggest:
			figures.append({"box": blobs[id], "parts": {id: true}})
			continue
		for figure: Dictionary in figures:
			var box: Rect2i = figure.box
			if box.grow(JOIN).intersects(blobs[id]):
				figure.box = box.merge(blobs[id])
				figure.parts[id] = true
				break
	return figures


## [param figure]'s box cut from [param image], with every pixel that is not one of its
## parts, or the soft edge (within 2 px) of one, made clear: neighbours' bits and faint
## marks inside the box stay out.
func _cut(image: Image, figure: Dictionary) -> Image:
	var box: Rect2i = figure.box
	var parts: Dictionary = figure.parts
	var piece: Image = image.get_region(box)
	for y: int in box.size.y:
		for x: int in box.size.x:
			if not _owned(box.position.x + x, box.position.y + y, parts, image):
				piece.set_pixel(x, y, Color(0, 0, 0, 0))
	return piece


## True when the sheet pixel (x, y) is a part of the figure, or near one.
func _owned(x: int, y: int, parts: Dictionary, image: Image) -> bool:
	var own: int = _labels[y * _width + x]
	if own != -1:
		return parts.has(own)
	for dy: int in range(-2, 3):
		for dx: int in range(-2, 3):
			var qx: int = x + dx
			var qy: int = y + dy
			if qx < 0 or qy < 0 or qx >= _width or qy >= image.get_height():
				continue
			var id: int = _labels[qy * _width + qx]
			if id != -1 and parts.has(id):
				return true
	return false


## Paints pale tints of a magenta key (the image AI's sparkle watermark: magenta mixed
## with white) with the key itself, so keying removes them. Figures have no such colours;
## their anti-aliased outlines are darker than this.
func _clear_key_tints(image: Image) -> void:
	var key: Color = image.get_pixel(2, 2)
	if key.r < 0.8 or key.b < 0.8 or key.g > 0.2:
		return
	for y: int in image.get_height():
		for x: int in image.get_width():
			var c: Color = image.get_pixel(x, y)
			if c.r > 0.85 and c.b > 0.8 and c.g < 0.85:
				image.set_pixel(x, y, key)


## Alpha-weighted mean x of [param image]'s pixels (the body's horizontal centre).
func _mass_centre_x(image: Image) -> float:
	var total: float = 0.0
	var sum: float = 0.0
	for y: int in image.get_height():
		for x: int in image.get_width():
			var a: float = image.get_pixel(x, y).a
			total += a
			sum += a * (x + 0.5)
	return sum / total if total > 0.0 else image.get_width() * 0.5
