extends RefCounted
## Procedural textures, generated once at load. No external image files.


static func _noise(seed_value: int, frequency: float) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed_value
	n.frequency = frequency
	return n


static func _finish(img: Image) -> ImageTexture:
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Speckled surface: base colour, grain and large stains.
static func grain(base: Color, amount: float, stains: float, seed_value: int, size := 128) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var blot := _noise(seed_value, 0.04).get_seamless_image(size, size)
	for y in size:
		for x in size:
			var v := 1.0 + rng.randf_range(-amount, amount) + (blot.get_pixel(x, y).r - 0.5) * stains
			img.set_pixel(x, y, Color(base.r * v, base.g * v, base.b * v))
	return _finish(img)


static func asphalt() -> ImageTexture:
	var tex := grain(Color(0.20, 0.20, 0.21), 0.22, 0.45, 7, 256)
	var img := tex.get_image()
	img.clear_mipmaps()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for crack in 14:
		var p := Vector2(rng.randf() * 256.0, rng.randf() * 256.0)
		var dir := Vector2.from_angle(rng.randf() * TAU)
		for step in rng.randi_range(30, 90):
			dir = dir.rotated(rng.randf_range(-0.35, 0.35))
			p += dir
			img.set_pixel(posmod(int(p.x), 256), posmod(int(p.y), 256), Color(0.08, 0.08, 0.09))
	return _finish(img)


## Interlocking pavers, the usual Israeli sidewalk.
static func pavers() -> ImageTexture:
	var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var tones: Array[Color] = [Color(0.55, 0.50, 0.45), Color(0.60, 0.53, 0.46), Color(0.50, 0.40, 0.36)]
	var colors: Array[Color] = []
	for i in 128:
		colors.append(tones[rng.randi() % tones.size()])
	for y in 128:
		var row := y / 16
		for x in 128:
			var sx := posmod(x + (16 if row % 2 == 1 else 0), 128)
			var c: Color = colors[row * 8 + sx / 32]
			if y % 16 == 0 or sx % 32 == 0:
				c = c.darkened(0.4)
			img.set_pixel(x, y, c * (1.0 + rng.randf_range(-0.06, 0.06)))
	return _finish(img)


## Painted curb stripes: alternating blocks along the texture's U axis.
static func curb(a: Color, b: Color) -> ImageTexture:
	var img := Image.create(64, 8, false, Image.FORMAT_RGB8)
	for y in 8:
		for x in 64:
			img.set_pixel(x, y, a if x < 32 else b)
	return _finish(img)


## One window bay of a facade (3m x 3m). Returns [albedo, emission].
static func facade(wall: Color, window_size: Vector2i, shutter: bool, seed_value: int) -> Array:
	var size := 64
	var bays := 4
	var img := Image.create(size * bays, size * bays, false, Image.FORMAT_RGB8)
	var glow := Image.create(size * bays, size * bays, false, Image.FORMAT_RGB8)
	glow.fill(Color.BLACK)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var stain := _noise(seed_value, 0.03).get_seamless_image(size * bays, size * bays)
	for y in size * bays:
		for x in size * bays:
			var v := 1.0 + rng.randf_range(-0.07, 0.07) + (stain.get_pixel(x, y).r - 0.5) * 0.25
			img.set_pixel(x, y, Color(wall.r * v, wall.g * v, wall.b * v))
	for by in bays:
		for bx in bays:
			var origin := Vector2i(bx * size + (size - window_size.x) / 2, by * size + 14)
			var lit := rng.randf() < 0.28
			var closed := shutter and rng.randf() < 0.35
			img.fill_rect(Rect2i(origin - Vector2i(3, 3), window_size + Vector2i(6, 6)), wall.darkened(0.3))
			var pane := Color(0.95, 0.72, 0.35) if lit else Color(0.12, 0.17, 0.23)
			img.fill_rect(Rect2i(origin, window_size), pane)
			if lit and not closed:
				glow.fill_rect(Rect2i(origin, window_size), Color(1.0, 0.68, 0.3))
			if closed:
				var drop := window_size.y * 3 / 4
				for sy in drop:
					var slat := Color(0.62, 0.60, 0.55) if sy % 4 != 0 else Color(0.38, 0.37, 0.34)
					img.fill_rect(Rect2i(origin.x, origin.y + sy, window_size.x, 1), slat)
			img.fill_rect(Rect2i(origin.x + window_size.x / 2, origin.y, 1, window_size.y), Color(0.35, 0.35, 0.35))
			img.fill_rect(Rect2i(origin.x - 4, origin.y + window_size.y + 3, window_size.x + 8, 3), wall.lightened(0.25))
	return [_finish(img), _finish(glow)]
