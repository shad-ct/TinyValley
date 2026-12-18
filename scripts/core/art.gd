class_name TVArt
extends RefCounted
## Texture registry and helpers. All art paths live here so packs can be swapped in one place.

const SHEETS: Dictionary = {
	"sl_plants": "res://assets/farm/sl_plants.png",
	"cv_crops": "res://assets/farm/cv_crops.png",
	"icon_carrot": "res://assets/icons/carrot.png",
	"icon_pumpkin": "res://assets/icons/pumpkin.png",
	"icon_golden_pumpkin": "res://assets/original/golden_pumpkin.png",
}

static var _cache: Dictionary = {}


static func tex(path: String) -> Texture2D:
	if _cache.has(path):
		return _cache[path] as Texture2D
	var t: Texture2D = null
	if path != "" and ResourceLoader.exists(path):
		t = load(path) as Texture2D
	if t == null:
		push_warning("Art: missing texture " + path)
		t = _placeholder(96, 192)
	_cache[path] = t
	return t


static func _placeholder(w: int, h: int) -> Texture2D:
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 0, 1, 0.8))
	return ImageTexture.create_from_image(img)


static func placeholder_icon() -> Texture2D:
	return _placeholder(16, 16)


static func region(path: String, rect: Rect2) -> AtlasTexture:
	var at: AtlasTexture = AtlasTexture.new()
	at.atlas = tex(path)
	at.region = rect
	return at


## spec = [sheet_id, col, row] on a 16 px grid.
static func frame(spec: Array) -> Texture2D:
	if spec.size() < 3:
		return placeholder_icon()
	var path: String = str(SHEETS.get(str(spec[0]), ""))
	return region(path, Rect2(int(spec[1]) * 16, int(spec[2]) * 16, 16, 16))


## Cozy Town character sheet: 16x24 frames; rows 0-3 idle (4 frames), rows 4-7 walk (6 frames); down, left, right, up.
static func character_frames(path: String) -> SpriteFrames:
	var key: String = "sf:" + path
	if _cache.has(key):
		return _cache[key] as SpriteFrames
	var sf: SpriteFrames = SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	var base: Texture2D = tex(path)
	var dirs: Array[String] = ["down", "left", "right", "up"]
	for i in dirs.size():
		var idle: String = "idle_" + dirs[i]
		sf.add_animation(idle)
		sf.set_animation_speed(idle, 4.0)
		sf.set_animation_loop(idle, true)
		for f in 4:
			var at: AtlasTexture = AtlasTexture.new()
			at.atlas = base
			at.region = Rect2(f * 16, i * 24, 16, 24)
			sf.add_frame(idle, at)
		var walk: String = "walk_" + dirs[i]
		sf.add_animation(walk)
		sf.set_animation_speed(walk, 10.0)
		sf.set_animation_loop(walk, true)
		for f in 6:
			var at2: AtlasTexture = AtlasTexture.new()
			at2.atlas = base
			at2.region = Rect2(f * 16, (4 + i) * 24, 16, 24)
			sf.add_frame(walk, at2)
	_cache[key] = sf
	return sf


static func portrait(path: String) -> AtlasTexture:
	return region(path, Rect2(0, 0, 16, 24))


## Horizontal animation strip -> SpriteFrames with one looping "default" animation.
static func strip_frames(path: String, fw: int, fh: int, fps: float) -> SpriteFrames:
	var key: String = "strip:" + path
	if _cache.has(key):
		return _cache[key] as SpriteFrames
	var sf: SpriteFrames = SpriteFrames.new()
	var base: Texture2D = tex(path)
	var n: int = maxi(1, int(base.get_width() / fw))
	sf.set_animation_speed("default", fps)
	sf.set_animation_loop("default", true)
	for i in n:
		var at: AtlasTexture = AtlasTexture.new()
		at.atlas = base
		at.region = Rect2(i * fw, 0, fw, fh)
		sf.add_frame("default", at)
	_cache[key] = sf
	return sf


## Builds a TileSet with one atlas source per texture (default 16x16, or 32x32 for Highgate Market). Returns the TileSet; source ids are 0..n-1.
static func tileset(paths: Array, tile_px: int = 16) -> TileSet:
	var ts: TileSet = TileSet.new()
	ts.tile_size = Vector2i(tile_px, tile_px)
	for p in paths:
		var src: TileSetAtlasSource = TileSetAtlasSource.new()
		var t: Texture2D = tex(str(p))
		src.texture = t
		src.texture_region_size = Vector2i(tile_px, tile_px)
		var cols: int = int(t.get_width() / tile_px)
		var rows: int = int(t.get_height() / tile_px)
		for y in rows:
			for x in cols:
				src.create_tile(Vector2i(x, y))
		ts.add_source(src)
	return ts


static func crop_texture(crop_id: String, stage: int, max_stage: int) -> Texture2D:
	var cd: Dictionary = GameData.crop(crop_id)
	var frames: Array = cd.get("frames", [])
	if frames.is_empty():
		return placeholder_icon()
	var idx: int = 0
	if max_stage > 0:
		idx = int(round(float(stage) * float(frames.size() - 1) / float(max_stage)))
	idx = clampi(idx, 0, frames.size() - 1)
	return frame(frames[idx])
