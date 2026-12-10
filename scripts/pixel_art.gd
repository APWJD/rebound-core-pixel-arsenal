extends Node

const OUTLINE_COLOR: Color = Color(0.04, 0.03, 0.08, 1.0)

var _cache: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_warm_core_textures()

func _warm_core_textures() -> void:
	get_particle_tex("chunk")
	get_particle_tex("star")
	get_particle_tex("plus")
	get_particle_tex("ring_spark")
	get_shadow_tex(16)
	get_shadow_tex(24)
	get_shadow_tex(44)

func _build_texture(cache_key: String, rows: PackedStringArray, palette: Dictionary, pixel_scale: int = 2, add_outline: bool = true) -> ImageTexture:
	if _cache.has(cache_key):
		return _cache[cache_key] as ImageTexture

	var src_h: int = rows.size()
	var src_w: int = 0
	for r: String in rows:
		src_w = maxi(src_w, r.length())

	var pad: int = 1 if add_outline else 0
	var gw: int = src_w + pad * 2
	var gh: int = src_h + pad * 2

	var logical: Array[Color] = []
	logical.resize(gw * gh)
	for idx: int in range(gw * gh):
		logical[idx] = Color(0.0, 0.0, 0.0, 0.0)

	for y: int in range(src_h):
		var row_str: String = rows[y]
		for x: int in range(row_str.length()):
			var ch: String = row_str.substr(x, 1)
			if ch != "." and ch != " " and palette.has(ch):
				var col: Color = palette[ch]
				logical[(y + pad) * gw + (x + pad)] = col

	if add_outline:
		var outlined: Array[Color] = logical.duplicate()
		var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
		for y: int in range(gh):
			for x: int in range(gw):
				if logical[y * gw + x].a > 0.05:
					continue
				for d: Vector2i in dirs:
					var nx: int = x + d.x
					var ny: int = y + d.y
					if nx >= 0 and nx < gw and ny >= 0 and ny < gh:
						if logical[ny * gw + nx].a > 0.5:
							outlined[y * gw + x] = OUTLINE_COLOR
							break
		logical = outlined

	var scale_i: int = maxi(1, pixel_scale)
	var img: Image = Image.create(gw * scale_i, gh * scale_i, false, Image.FORMAT_RGBA8)
	for y: int in range(gh):
		for x: int in range(gw):
			var c: Color = logical[y * gw + x]
			if c.a <= 0.001:
				continue
			for sy: int in range(scale_i):
				for sx: int in range(scale_i):
					img.set_pixel(x * scale_i + sx, y * scale_i + sy, c)

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[cache_key] = tex
	return tex

func get_shadow_tex(width_px: int = 16) -> ImageTexture:
	var key: String = "shadow_%d" % width_px
	if _cache.has(key):
		return _cache[key] as ImageTexture
	var w: int = maxi(8, width_px)
	var h: int = maxi(4, int(round(float(w) * 0.42)))
	var img: Image = Image.create(w * 2, h * 2, false, Image.FORMAT_RGBA8)
	var cx: float = float(w - 1) * 0.5
	var cy: float = float(h - 1) * 0.5
	for y: int in range(h):
		for x: int in range(w):
			var dx: float = (float(x) - cx) / maxf(cx, 1.0)
			var dy: float = (float(y) - cy) / maxf(cy, 1.0)
			var d2: float = dx * dx + dy * dy
			if d2 <= 1.0:
				var alpha: float = 0.42 if d2 < 0.55 else 0.24
				var c: Color = Color(0.02, 0.02, 0.05, alpha)
				for sy: int in range(2):
					for sx: int in range(2):
						img.set_pixel(x * 2 + sx, y * 2 + sy, c)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

func get_player_frames() -> Array[ImageTexture]:
	return get_character_frames("gauntlet")

func get_character_frames(char_id: String) -> Array[ImageTexture]:
	var pal: Dictionary = {
		"H": Color(0.92, 0.98, 1.0, 1.0),
		"C": Color(0.20, 0.90, 1.0, 1.0),
		"B": Color(0.14, 0.48, 0.78, 1.0),
		"D": Color(0.10, 0.22, 0.42, 1.0),
		"S": Color(0.26, 0.30, 0.44, 1.0),
		"G": Color(1.0, 0.84, 0.26, 1.0),
		"R": Color(0.95, 0.28, 0.48, 1.0)
	}
	match char_id:
		"gunner":
			pal = {
				"H": Color(1.0, 0.95, 0.85, 1.0),
				"C": Color(1.0, 0.32, 0.38, 1.0),
				"B": Color(0.24, 0.58, 0.46, 1.0),
				"D": Color(0.14, 0.32, 0.26, 1.0),
				"S": Color(0.34, 0.38, 0.46, 1.0),
				"G": Color(1.0, 0.82, 0.24, 1.0),
				"R": Color(0.24, 0.92, 1.0, 1.0)
			}
		"laser":
			pal = {
				"H": Color(1.0, 1.0, 1.0, 1.0),
				"C": Color(0.36, 1.0, 0.82, 1.0),
				"B": Color(0.76, 0.86, 0.96, 1.0),
				"D": Color(0.32, 0.44, 0.64, 1.0),
				"S": Color(0.20, 0.58, 0.68, 1.0),
				"G": Color(0.28, 0.96, 1.0, 1.0),
				"R": Color(0.96, 0.36, 0.84, 1.0)
			}
		"hook":
			pal = {
				"H": Color(1.0, 0.96, 0.80, 1.0),
				"C": Color(1.0, 0.82, 0.22, 1.0),
				"B": Color(0.28, 0.38, 0.66, 1.0),
				"D": Color(0.16, 0.20, 0.38, 1.0),
				"S": Color(0.56, 0.50, 0.38, 1.0),
				"G": Color(1.0, 0.60, 0.16, 1.0),
				"R": Color(0.92, 0.24, 0.30, 1.0)
			}
		"molotov":
			pal = {
				"H": Color(1.0, 0.96, 0.78, 1.0),
				"C": Color(1.0, 0.56, 0.16, 1.0),
				"B": Color(0.42, 0.22, 0.24, 1.0),
				"D": Color(0.24, 0.12, 0.16, 1.0),
				"S": Color(0.36, 0.32, 0.34, 1.0),
				"G": Color(1.0, 0.88, 0.24, 1.0),
				"R": Color(1.0, 0.28, 0.18, 1.0)
			}

	var head_row_0: String = ".....CCCCCC....."
	var head_row_1: String = "....CHHHHHHC...."
	if char_id == "hook":
		head_row_0 = "..GG.CCCCCC.GG.."
		head_row_1 = "...GCHHHHHHCG..."
	elif char_id == "molotov":
		head_row_0 = "....RRRRRRRR...."
		head_row_1 = "...RCHHHHHHCR..."
	elif char_id == "gunner":
		head_row_0 = "....SSSSSSSS...."
		head_row_1 = "...SSCCCCCCSS..."

	var idle_0: PackedStringArray = PackedStringArray([
		head_row_0,
		head_row_1,
		"...CCBBBBBBCC...",
		"...CBHHHHHHBC...",
		"...CCDDDDDDCC...",
		"..SSBBBBBBBBSS..",
		"..SCBGGGGGGBCS..",
		"..CCBGHCCCHGBC..",
		"...DBBBBBBBBD...",
		"...DBRRCCRRBD...",
		"....BBBBBBBB....",
		"....BDDDDDDB....",
		"....BBD..DBB....",
		"....BBD..DBB....",
		"...SSSD..DSSS..."
	])
	var idle_1: PackedStringArray = PackedStringArray([
		"................",
		head_row_0,
		head_row_1,
		"...CCBBBBBBCC...",
		"...CBHHHHHHBC...",
		"..SSCDDDDDDCSS..",
		"..SCBBBBBBBBCS..",
		"..CCBGHCCCHGBC..",
		"...DBBBBBBBBD...",
		"...DBRRCCRRBD...",
		"....BBBBBBBB....",
		"....BDDDDDDB....",
		"....BBD..DBB....",
		"...SSSD..DSSS...",
		"................"
	])
	var run_0: PackedStringArray = PackedStringArray([
		head_row_0,
		head_row_1,
		"...CCBBBBBBCC...",
		"...CBHHHHHHBC...",
		"..SSCDDDDDDCSS..",
		"..SCBBBBBBBBCS..",
		"...CBGHCCCHGB...",
		"...DBBBBBBBBD...",
		"..RRDBBBBBBD....",
		".RRR.BDDDDDB....",
		"....BB....BB....",
		"...SSD.....SS...",
		"..SS........SS..",
		"................",
		"................"
	])
	var run_1: PackedStringArray = PackedStringArray([
		head_row_0,
		head_row_1,
		"...CCBBBBBBCC...",
		"...CBHHHHHHBC...",
		"..SSCDDDDDDCSS..",
		"..SCBBBBBBBBCS..",
		"...CBGHCCCHGB...",
		"...DBBBBBBBBD...",
		"....DBBBBBBD.RR.",
		"....BDDDDDB..RRR",
		".....BB..BB.....",
		"....SS....DSS...",
		"..........SS....",
		"................",
		"................"
	])
	var dash_0: PackedStringArray = PackedStringArray([
		"................",
		"...CCCCCCCCCC...",
		"..CHHHHHHHHHHC..",
		".CCBBBBBBBBBBCC.",
		"CCCHHHHHHHHHHCCC",
		".CCBBBBGGGBBBCC.",
		"..CCBBBBBBBBCC..",
		"...CCCCCCCCCC...",
		"................",
		"................",
		"................",
		"................",
		"................",
		"................",
		"................"
	])
	return [
		_build_texture("char_%s_idle_0" % char_id, idle_0, pal, 2, true),
		_build_texture("char_%s_idle_1" % char_id, idle_1, pal, 2, true),
		_build_texture("char_%s_run_0" % char_id, run_0, pal, 2, true),
		_build_texture("char_%s_run_1" % char_id, run_1, pal, 2, true),
		_build_texture("char_%s_dash_0" % char_id, dash_0, pal, 2, true)
	]

func get_gauntlet_tex(overdrive: bool) -> ImageTexture:
	return get_weapon_held_tex("gauntlet", overdrive)

func get_weapon_held_tex(char_id: String, overdrive: bool) -> ImageTexture:
	var key: String = "held_%s_%d" % [char_id, 1 if overdrive else 0]
	match char_id:
		"gunner":
			var pal_g: Dictionary = {
				"W": Color(1.0, 1.0, 1.0, 1.0),
				"S": Color(0.56, 0.62, 0.74, 1.0),
				"D": Color(0.24, 0.28, 0.38, 1.0),
				"C": Color(1.0, 0.36, 0.52, 1.0) if overdrive else Color(0.28, 0.94, 1.0, 1.0),
				"Y": Color(1.0, 0.86, 0.24, 1.0)
			}
			return _build_texture(key, PackedStringArray([
				"....SS......",
				".DDSSSSSSSSY",
				"DDDDCCSSSSWW",
				".DDDD..DD...",
				"..DD...DD..."
			]), pal_g, 2, true)
		"laser":
			var pal_l: Dictionary = {
				"W": Color(1.0, 1.0, 1.0, 1.0),
				"C": Color(1.0, 0.40, 0.72, 1.0) if overdrive else Color(0.36, 1.0, 0.84, 1.0),
				"B": Color(0.72, 0.84, 0.96, 1.0),
				"D": Color(0.26, 0.38, 0.56, 1.0)
			}
			return _build_texture(key, PackedStringArray([
				".......CCCC.",
				".DDBBBBBWWCC",
				"DDBCCCCCWWWW",
				".DDBBBBBWWCC",
				".......CCCC."
			]), pal_l, 2, true)
		"hook":
			var pal_h: Dictionary = {
				"W": Color(1.0, 1.0, 1.0, 1.0),
				"Y": Color(1.0, 0.84, 0.24, 1.0),
				"S": Color(0.68, 0.74, 0.86, 1.0),
				"D": Color(0.28, 0.32, 0.46, 1.0)
			}
			return _build_texture(key, PackedStringArray([
				".......SSS..",
				"......SSWS..",
				".YYYYDDDDWW.",
				".YYYYDDDDWW.",
				"......SSWS..",
				".......SSS.."
			]), pal_h, 2, true)
		"molotov":
			var pal_m: Dictionary = {
				"W": Color(1.0, 1.0, 0.90, 1.0),
				"F": Color(1.0, 0.88, 0.22, 1.0),
				"R": Color(1.0, 0.36, 0.14, 1.0),
				"G": Color(0.32, 0.82, 0.42, 1.0),
				"O": Color(0.92, 0.52, 0.16, 1.0)
			}
			return _build_texture(key, PackedStringArray([
				".....FFR....",
				"....FFWR....",
				"...GGGG.....",
				"..GOOOOOG...",
				"..GOWWWOG...",
				"..GOOOOOG...",
				"...GGGGG...."
			]), pal_m, 2, true)
		_:
			var pal_def: Dictionary = {
				"W": Color(1.0, 1.0, 1.0, 1.0),
				"C": Color(1.0, 0.36, 0.56, 1.0) if overdrive else Color(0.24, 0.96, 1.0, 1.0),
				"B": Color(0.68, 0.14, 0.36, 1.0) if overdrive else Color(0.12, 0.56, 0.84, 1.0),
				"G": Color(1.0, 0.86, 0.28, 1.0)
			}
			return _build_texture(key, PackedStringArray([
				"....CCC...",
				".....CCC..",
				"..GG..CWC.",
				".GGGG.CWWC",
				".GGGG.CWWC",
				"..GG..CWC.",
				".....CCC..",
				"....CCC..."
			]), pal_def, 2, true)

func get_weapon_icon_tex(char_id: String) -> ImageTexture:
	var key: String = "wicon_" + char_id
	var pal: Dictionary = {
		"W": Color(1.0, 1.0, 1.0, 1.0),
		"C": Color(0.28, 0.94, 1.0, 1.0),
		"M": Color(0.36, 1.0, 0.80, 1.0),
		"Y": Color(1.0, 0.86, 0.24, 1.0),
		"O": Color(1.0, 0.50, 0.16, 1.0),
		"R": Color(1.0, 0.26, 0.36, 1.0),
		"G": Color(0.34, 0.84, 0.44, 1.0),
		"S": Color(0.64, 0.70, 0.82, 1.0),
		"D": Color(0.28, 0.32, 0.46, 1.0)
	}
	match char_id:
		"gunner":
			return _build_texture(key, PackedStringArray([
				"............",
				"....SSSS....",
				".DDSSSSSSSY.",
				"DDDDCCSSSSWW",
				"DDDD..DD....",
				".DD...DD....",
				"......DD....",
				"............"
			]), pal, 3, true)
		"laser":
			return _build_texture(key, PackedStringArray([
				".......MMMM.",
				"..SSSSSMMWW.",
				".DDMMMMWWWW.",
				"DDDWWWWWWWW.",
				".DDMMMMWWWW.",
				"..SSSSSMMWW.",
				".......MMMM.",
				"............"
			]), pal, 3, true)
		"hook":
			return _build_texture(key, PackedStringArray([
				".......SSS..",
				"......SSWS..",
				".....SS..SS.",
				"YYYYDDDDWWWW",
				"YYYYDDDDWWWW",
				".....SS..SS.",
				"......SSWS..",
				".......SSS.."
			]), pal, 3, true)
		"molotov":
			return _build_texture(key, PackedStringArray([
				".....YYR....",
				"....YYWRR...",
				"....GGGG....",
				"...GOOOOG...",
				"..GOOWWWOG..",
				"..GOOOOOOG..",
				"..GOOOOOOG..",
				"...GGGGGG..."
			]), pal, 3, true)
		_:
			return _build_texture(key, PackedStringArray([
				"....CCCC....",
				".....CCCC...",
				"..YY..CWWC..",
				".YYYY.CWWWC.",
				".YYYY.CWWWC.",
				"..YY..CWWC..",
				".....CCCC...",
				"....CCCC...."
			]), pal, 3, true)

func get_projectile_tex(kind: String) -> ImageTexture:
	var key: String = "proj_" + kind
	match kind:
		"bullet":
			return _build_texture(key, PackedStringArray([
				"..YYYY..",
				"YYWWWWWC",
				"YYWWWWWC",
				"..YYYY.."
			]), {
				"W": Color(1.0, 1.0, 1.0, 1.0),
				"Y": Color(1.0, 0.88, 0.26, 1.0),
				"C": Color(0.28, 0.96, 1.0, 1.0)
			}, 2, true)
		"hook_claw":
			return _build_texture(key, PackedStringArray([
				"...SSS..",
				"....SWS.",
				"YYYYWWWW",
				"YYYYWWWW",
				"....SWS.",
				"...SSS.."
			]), {
				"W": Color(1.0, 1.0, 1.0, 1.0),
				"S": Color(0.72, 0.78, 0.90, 1.0),
				"Y": Color(1.0, 0.84, 0.24, 1.0)
			}, 2, true)
		"molotov":
			return _build_texture(key, PackedStringArray([
				"...YY...",
				"..GWRG..",
				".GOOOOG.",
				".GOWWOG.",
				".GOOOOG.",
				"..GGGG.."
			]), {
				"W": Color(1.0, 1.0, 1.0, 1.0),
				"Y": Color(1.0, 0.90, 0.24, 1.0),
				"R": Color(1.0, 0.30, 0.14, 1.0),
				"G": Color(0.32, 0.86, 0.44, 1.0),
				"O": Color(1.0, 0.54, 0.16, 1.0)
			}, 2, true)
		"napalm_0":
			return _build_texture(key, PackedStringArray([
				"...YY...",
				"..YWWY..",
				".OYWWYO.",
				"ROYYYYOR",
				"RROOOORR",
				".RRRRRR."
			]), {
				"W": Color(1.0, 1.0, 0.92, 0.95),
				"Y": Color(1.0, 0.88, 0.22, 0.95),
				"O": Color(1.0, 0.52, 0.14, 0.90),
				"R": Color(0.95, 0.22, 0.14, 0.85)
			}, 2, false)
		"blue_napalm_0":
			return _build_texture(key, PackedStringArray([
				"...CC...",
				"..CWWC..",
				".BCWWCB.",
				"DBCCCCBD",
				"DDBBBBDD",
				".DDDDDD."
			]), {
				"W": Color(1.0, 1.0, 1.0, 0.96),
				"C": Color(0.38, 0.98, 1.0, 0.95),
				"B": Color(0.20, 0.62, 1.0, 0.90),
				"D": Color(0.32, 0.28, 0.92, 0.85)
			}, 2, false)
		"blue_napalm_1":
			return _build_texture(key, PackedStringArray([
				"..CC....",
				".CWWCC..",
				".BCCCCB.",
				"DBBBBBBD",
				".DDDDDD."
			]), {
				"W": Color(1.0, 1.0, 1.0, 0.96),
				"C": Color(0.38, 0.98, 1.0, 0.95),
				"B": Color(0.20, 0.62, 1.0, 0.90),
				"D": Color(0.32, 0.28, 0.92, 0.85)
			}, 2, false)
		"crescent_wave":
			return _build_texture(key, PackedStringArray([
				"..PPPP....",
				"....PPCC..",
				".....CCWW.",
				"......CWWW",
				"......CWWW",
				".....CCWW.",
				"....PPCC..",
				"..PPPP...."
			]), {
				"W": Color(1.0, 1.0, 1.0, 0.98),
				"C": Color(0.76, 0.48, 1.0, 0.96),
				"P": Color(0.46, 0.24, 0.92, 0.82)
			}, 2, true)
		_:
			return _build_texture(key, PackedStringArray([
				"..YY....",
				".YWWYY..",
				".OYYYYO.",
				"ROOOOOOR",
				".RRRRRR."
			]), {
				"W": Color(1.0, 1.0, 0.92, 0.95),
				"Y": Color(1.0, 0.88, 0.22, 0.95),
				"O": Color(1.0, 0.52, 0.14, 0.90),
				"R": Color(0.95, 0.22, 0.14, 0.85)
			}, 2, false)

func get_slash_wave_tex(overdrive: bool) -> ImageTexture:
	var key: String = "slash_od" if overdrive else "slash_norm"
	var pal: Dictionary = {
		"W": Color(1.0, 1.0, 1.0, 0.98),
		"C": Color(1.0, 0.42, 0.65, 0.92) if overdrive else Color(0.26, 0.96, 1.0, 0.92),
		"B": Color(0.85, 0.18, 0.42, 0.65) if overdrive else Color(0.12, 0.62, 0.95, 0.65)
	}
	var rows: PackedStringArray = PackedStringArray([
		"..BBBB......",
		"....BBBBCC..",
		"......CCCWW.",
		".......CCWWW",
		"........CWWW",
		"........CWWW",
		".......CCWWW",
		"......CCCWW.",
		"....BBBBCC..",
		"..BBBB......"
	])
	return _build_texture(key, rows, pal, 3, false)

func get_orb_frames(tier: int) -> Array[ImageTexture]:
	var colors: Array[Color] = [
		Color(0.18, 0.90, 1.0, 1.0),
		Color(0.24, 1.0, 0.62, 1.0),
		Color(1.0, 0.86, 0.24, 1.0),
		Color(1.0, 0.50, 0.16, 1.0),
		Color(1.0, 0.26, 0.74, 1.0),
		Color(0.72, 0.36, 1.0, 1.0),
		Color(0.96, 0.92, 1.0, 1.0),
		Color(1.0, 0.82, 0.32, 1.0)
	]
	var base: Color = colors[clampi(tier - 1, 0, colors.size() - 1)]
	var dark: Color = base.darkened(0.36)
	var pal: Dictionary = {
		"W": Color(1.0, 1.0, 1.0, 1.0),
		"C": base,
		"D": dark
	}
	var f0: PackedStringArray = PackedStringArray([
		"....CCCC....",
		"..CCWWWWCC..",
		".CWWCCCCDDC.",
		".CWCCWWCCDC.",
		"CCCWWWWWWCDC",
		"CCCWWWWWWCDC",
		".CDCCWWCCDC.",
		".CDDCCCCDDC.",
		"..CCDDDDCC..",
		"....DDDD...."
	])
	var f1: PackedStringArray = PackedStringArray([
		"....CCCC....",
		"..CCCCCCCC..",
		".CCWWCCWWCC.",
		".CWWWWWWWWC.",
		"CCWWCCCCWWDC",
		"CCWWCCCCWWDC",
		".CDWWWWWWDC.",
		".CCDDCCDDCC.",
		"..CCDDDDCC..",
		"....DDDD...."
	])
	return [
		_build_texture("orb_t%d_0" % tier, f0, pal, 2, true),
		_build_texture("orb_t%d_1" % tier, f1, pal, 2, true)
	]

func get_bumper_tex(lit: bool) -> ImageTexture:
	var key: String = "bumper_lit" if lit else "bumper_idle"
	var pal: Dictionary = {
		"W": Color(1.0, 1.0, 1.0, 1.0),
		"G": Color(1.0, 0.90, 0.28, 1.0) if lit else Color(0.92, 0.68, 0.18, 1.0),
		"C": Color(1.0, 0.95, 0.55, 1.0) if lit else Color(0.20, 0.88, 1.0, 1.0),
		"B": Color(0.22, 0.38, 0.62, 1.0),
		"D": Color(0.11, 0.18, 0.32, 1.0)
	}
	var rows: PackedStringArray = PackedStringArray([
		"......GGGGGG......",
		"....GGCCCCCCGG....",
		"...GCWWWWWWWWCG...",
		"..GCWWBBBBBBWWCG..",
		".GCWWBCCCCCCBWWCG.",
		".GCWBCWWWWWWCBWCG.",
		"GCWWBCWGGGGWCBWWCG",
		"GCWWBCWGGGGWCBWWCG",
		"GCWWBCWGGGGWCBWWCG",
		"GCWWBCWGGGGWCBWWCG",
		".GCWBCWWWWWWCBWCG.",
		".GCWWBCCCCCCBWWCG.",
		"..GCWWBBBBBBWWCG..",
		"...GDDDDDDDDDDG...",
		"....GGDDDDDDGG....",
		"......GGGGGG......"
	])
	return _build_texture(key, rows, pal, 2, true)

func get_pillar_tex(biome_idx: int) -> ImageTexture:
	var key: String = "pillar_b%d" % biome_idx
	var pal: Dictionary = {
		"W": Color(0.92, 0.98, 1.0, 1.0),
		"C": Color(0.22, 0.90, 1.0, 1.0),
		"M": Color(0.30, 0.38, 0.56, 1.0),
		"D": Color(0.14, 0.18, 0.30, 1.0)
	}
	match biome_idx:
		1:
			pal = {
				"W": Color(1.0, 0.92, 0.42, 1.0),
				"C": Color(1.0, 0.46, 0.14, 1.0),
				"M": Color(0.36, 0.24, 0.22, 1.0),
				"D": Color(0.18, 0.11, 0.12, 1.0)
			}
		2:
			pal = {
				"W": Color(1.0, 1.0, 1.0, 1.0),
				"C": Color(0.46, 0.98, 0.96, 1.0),
				"M": Color(0.24, 0.62, 0.82, 1.0),
				"D": Color(0.12, 0.32, 0.52, 1.0)
			}
		3:
			pal = {
				"W": Color(1.0, 0.86, 1.0, 1.0),
				"C": Color(0.84, 0.34, 1.0, 1.0),
				"M": Color(0.34, 0.20, 0.52, 1.0),
				"D": Color(0.16, 0.09, 0.28, 1.0)
			}
		4:
			pal = {
				"W": Color(0.92, 1.0, 0.96, 1.0),
				"C": Color(0.28, 1.0, 0.56, 1.0),
				"M": Color(0.20, 0.48, 0.38, 1.0),
				"D": Color(0.08, 0.24, 0.18, 1.0)
			}
		5:
			pal = {
				"W": Color(1.0, 0.98, 0.86, 1.0),
				"C": Color(1.0, 0.84, 0.22, 1.0),
				"M": Color(0.58, 0.36, 0.16, 1.0),
				"D": Color(0.28, 0.14, 0.08, 1.0)
			}
		6:
			pal = {
				"W": Color(1.0, 0.92, 0.98, 1.0),
				"C": Color(1.0, 0.36, 0.78, 1.0),
				"M": Color(0.46, 0.18, 0.44, 1.0),
				"D": Color(0.20, 0.07, 0.22, 1.0)
			}
		7:
			pal = {
				"W": Color(0.94, 1.0, 0.78, 1.0),
				"C": Color(0.56, 1.0, 0.22, 1.0),
				"M": Color(0.24, 0.46, 0.16, 1.0),
				"D": Color(0.10, 0.22, 0.07, 1.0)
			}
		8:
			pal = {
				"W": Color(1.0, 0.92, 0.86, 1.0),
				"C": Color(1.0, 0.28, 0.56, 1.0),
				"M": Color(0.54, 0.24, 0.30, 1.0),
				"D": Color(0.24, 0.08, 0.14, 1.0)
			}
		9:
			pal = {
				"W": Color(1.0, 0.98, 0.80, 1.0),
				"C": Color(1.0, 0.68, 0.18, 1.0),
				"M": Color(0.56, 0.30, 0.12, 1.0),
				"D": Color(0.26, 0.11, 0.05, 1.0)
			}
		10:
			pal = {
				"W": Color(0.98, 0.96, 1.0, 1.0),
				"C": Color(0.76, 0.62, 1.0, 1.0),
				"M": Color(0.38, 0.34, 0.62, 1.0),
				"D": Color(0.16, 0.14, 0.32, 1.0)
			}
		11:
			pal = {
				"W": Color(0.88, 1.0, 0.98, 1.0),
				"C": Color(0.18, 0.96, 0.78, 1.0),
				"M": Color(0.14, 0.44, 0.48, 1.0),
				"D": Color(0.06, 0.20, 0.24, 1.0)
			}
		12:
			pal = {
				"W": Color(1.0, 0.96, 1.0, 1.0),
				"C": Color(1.0, 0.36, 0.88, 1.0),
				"M": Color(0.42, 0.20, 0.56, 1.0),
				"D": Color(0.18, 0.08, 0.28, 1.0)
			}

	var rows: PackedStringArray = PackedStringArray([
		"..MMMMMMMMMMMMMMMM..",
		".MMWWWWWWWWWWWWWWMM.",
		"MMWMMMMMMMMMMMMMMWMM",
		"MWMMCCCCCCCCCCCCMMWM",
		"MWMCWWWWWWWWWWWWCMWM",
		"MWMCWMMMMMMMMMMWCMWM",
		"MWMCWMCCCCCCCCMWCMWM",
		"MWMCWMCWWWWWWCMWCMWM",
		"MWMCWMCWWWWWWCMWCMWM",
		"MWMCWMCWWWWWWCMWCMWM",
		"MWMCWMCWWWWWWCMWCMWM",
		"MWMCWMCCCCCCCCMWCMWM",
		"MWMCWMMMMMMMMMMWCMWM",
		"MWMCWWWWWWWWWWWWCMWM",
		"MWMMCCCCCCCCCCCCMMWM",
		"MMDDMMMMMMMMMMMMDDMM",
		".DDDDDDDDDDDDDDDDDD.",
		"..DDDDDDDDDDDDDDDD.."
	])
	return _build_texture(key, rows, pal, 2, true)

func get_bolt_tex(mode: int, deflected: bool) -> ImageTexture:
	var key: String = "bolt_m%d_d%d" % [mode, 1 if deflected else 0]
	if mode == 2:
		var m_pal: Dictionary = {
			"W": Color(1.0, 1.0, 1.0, 1.0),
			"R": Color(0.28, 1.0, 0.88, 1.0) if deflected else Color(1.0, 0.24, 0.36, 1.0),
			"Y": Color(1.0, 0.86, 0.24, 1.0),
			"D": Color(0.22, 0.24, 0.36, 1.0)
		}
		var mine_rows: PackedStringArray = PackedStringArray([
			"....RR....",
			"..DDDDDD..",
			".DDRYYYRD.",
			".DRYWWRYD.",
			"RDRYWWRYDR",
			"RDRYWWRYDR",
			".DRYWWRYD.",
			".DDRYYYRD.",
			"..DDDDDD..",
			"....RR...."
		])
		return _build_texture(key, mine_rows, m_pal, 2, true)
	elif mode == 3:
		var mag_col: Color = Color(0.28, 1.0, 0.88, 1.0) if deflected else Color(1.0, 0.48, 0.12, 1.0)
		return _build_texture(key, PackedStringArray([
			"..CCCC..",
			".CCWWCC.",
			"CCWWWWCC",
			"CCWWWWCC",
			".CCDDCC.",
			"..DDDD.."
		]), {
			"W": Color(1.0, 0.96, 0.68, 1.0),
			"C": mag_col,
			"D": mag_col.darkened(0.4)
		}, 2, true)
	elif mode == 4:
		var ice_col: Color = Color(0.28, 1.0, 0.88, 1.0) if deflected else Color(0.42, 0.92, 1.0, 1.0)
		return _build_texture(key, PackedStringArray([
			"....CCC....",
			"..CCCWWCC..",
			"CCCCWWWWWWC",
			"..CCCWWCC..",
			"....CCC...."
		]), {
			"W": Color(1.0, 1.0, 1.0, 1.0),
			"C": ice_col
		}, 2, true)
	elif mode == 5:
		var sp_col: Color = Color(0.28, 1.0, 0.88, 1.0) if deflected else Color(0.32, 1.0, 0.56, 1.0)
		return _build_texture(key, PackedStringArray([
			"...YY...",
			".CCWWCC.",
			"YWWWWWWY",
			".CCWWCC.",
			"...YY..."
		]), {
			"W": Color(1.0, 1.0, 1.0, 1.0),
			"C": sp_col,
			"Y": Color(1.0, 0.94, 0.30, 1.0)
		}, 2, true)
	elif mode == 6:
		var si_col: Color = Color(0.28, 1.0, 0.88, 1.0) if deflected else Color(0.56, 0.36, 1.0, 1.0)
		return _build_texture(key, PackedStringArray([
			"..CCCC..",
			".CCWWCC.",
			"CCWBBWCC",
			".CCWWCC.",
			"..CCCC.."
		]), {
			"W": Color(1.0, 1.0, 1.0, 1.0),
			"C": si_col,
			"B": Color(0.18, 0.42, 1.0, 1.0)
		}, 2, true)
	elif mode == 7:
		var sc_col: Color = Color(0.28, 1.0, 0.88, 1.0) if deflected else Color(1.0, 0.20, 0.48, 1.0)
		var sc_gold: Color = Color(1.0, 0.92, 0.40, 1.0) if deflected else Color(1.0, 0.82, 0.24, 1.0)
		return _build_texture(key, PackedStringArray([
			"...CCCCC...",
			".CCWWWWWCC.",
			"CWWCCGGCCWC",
			"CWCC....CCC",
			"CCC......CC",
			".CC........",
			"..CC......."
		]), {
			"W": Color(1.0, 1.0, 1.0, 1.0),
			"C": sc_col,
			"G": sc_gold
		}, 2, true)
	elif mode == 8:
		var pr_col: Color = Color(0.28, 1.0, 0.88, 1.0) if deflected else Color(1.0, 0.42, 0.94, 1.0)
		return _build_texture(key, PackedStringArray([
			"....YY....",
			"..CCWWCC..",
			".CWWGGWWC.",
			"YWWGGGGWWY",
			"YWWGGGGWWY",
			".CWWGGWWC.",
			"..CCWWCC..",
			"....YY...."
		]), {
			"W": Color(1.0, 1.0, 1.0, 1.0),
			"C": pr_col,
			"G": Color(0.32, 0.96, 1.0, 1.0),
			"Y": Color(1.0, 0.90, 0.28, 1.0)
		}, 2, true)
	elif mode == 9:
		var bh_ring: Color = Color(0.28, 1.0, 0.88, 1.0) if deflected else Color(0.92, 0.34, 1.0, 1.0)
		return _build_texture(key, PackedStringArray([
			"...GGGG...",
			".GCCCCCCCG",
			"GCCWWWWCCG",
			"GCWWDDWWCG",
			"GCWDDDDWCG",
			"GCWDDDDWCG",
			"GCWWDDWWCG",
			"GCCWWWWCCG",
			".GCCCCCCCG",
			"...GGGG..."
		]), {
			"W": Color(1.0, 0.92, 1.0, 1.0),
			"C": bh_ring,
			"G": Color(1.0, 0.82, 0.24, 1.0),
			"D": Color(0.05, 0.02, 0.10, 1.0)
		}, 2, true)

	var main_col: Color = Color(0.28, 1.0, 0.88, 1.0) if deflected else (Color(1.0, 0.65, 0.18, 1.0) if mode == 1 else Color(1.0, 0.22, 0.38, 1.0))
	var pal: Dictionary = {
		"W": Color(1.0, 1.0, 1.0, 1.0),
		"C": main_col,
		"D": main_col.darkened(0.35)
	}
	var rows: PackedStringArray = PackedStringArray([
		".....CCC...",
		"..CCCCWWCC.",
		"DDDDWWWWWWC",
		"..CCCCWWCC.",
		".....CCC..."
	])
	return _build_texture(key, rows, pal, 2, true)

func get_pickup_tex(kind: int) -> ImageTexture:
	var key: String = "pickup_%d" % kind
	match kind:
		0:
			var h_pal: Dictionary = {
				"W": Color(1.0, 1.0, 1.0, 1.0),
				"R": Color(1.0, 0.24, 0.42, 1.0),
				"D": Color(0.68, 0.10, 0.26, 1.0)
			}
			var h_rows: PackedStringArray = PackedStringArray([
				".RRR..RRR.",
				"RWWWRRRRRR",
				"RWRRRRRRRD",
				"RRRRRRRRRD",
				".RRRRRRRD.",
				"..RRRRRD..",
				"...RRRD...",
				"....RD...."
			])
			return _build_texture(key, h_rows, h_pal, 2, true)
		1:
			var b_pal: Dictionary = {
				"W": Color(1.0, 1.0, 1.0, 1.0),
				"C": Color(0.24, 0.96, 1.0, 1.0),
				"Y": Color(1.0, 0.88, 0.24, 1.0),
				"D": Color(0.14, 0.34, 0.56, 1.0)
			}
			var b_rows: PackedStringArray = PackedStringArray([
				"...YYYY...",
				"..DDDDDD..",
				"..DCCWCD..",
				"..DCWWCD..",
				"..DWWCCD..",
				"..DCWWCD..",
				"..DCCWCD..",
				"..DDDDDD.."
			])
			return _build_texture(key, b_rows, b_pal, 2, true)
		3:
			var mp_pal: Dictionary = {
				"W": Color(1.0, 1.0, 1.0, 1.0),
				"Y": Color(1.0, 0.86, 0.28, 1.0),
				"G": Color(0.72, 0.88, 1.0, 1.0),
				"B": Color(0.24, 0.58, 1.0, 1.0),
				"D": Color(0.14, 0.28, 0.72, 1.0)
			}
			var mp_rows: PackedStringArray = PackedStringArray([
				"...YYYY...",
				"....GG....",
				"...GBBG...",
				"..GBWWBG..",
				".GBBWWBBD.",
				".GBBBBBBD.",
				"..GBBBDD..",
				"...DDDD..."
			])
			return _build_texture(key, mp_rows, mp_pal, 2, true)
		_:
			var g_pal: Dictionary = {
				"W": Color(1.0, 1.0, 1.0, 1.0),
				"G": Color(1.0, 0.86, 0.24, 1.0),
				"O": Color(0.92, 0.54, 0.12, 1.0)
			}
			var g_rows: PackedStringArray = PackedStringArray([
				"....GG....",
				"...GWWG...",
				"..GWWWWG..",
				".GWWGGWWG.",
				".GGGGGGGG.",
				"..GGGGGO..",
				"...GGGO...",
				"....GO...."
			])
			return _build_texture(key, g_rows, g_pal, 2, true)

func get_enemy_frames(archetype: int) -> Array[ImageTexture]:
	match archetype:
		0:
			var pal0: Dictionary = {
				"W": Color(1.0, 1.0, 1.0, 1.0),
				"R": Color(0.95, 0.22, 0.44, 1.0),
				"D": Color(0.52, 0.10, 0.26, 1.0),
				"S": Color(0.32, 0.36, 0.52, 1.0),
				"Y": Color(1.0, 0.86, 0.28, 1.0)
			}
			return [
				_build_texture("enemy_drone_0", PackedStringArray([
					"SS..........SS",
					"SSR..RRRR..RSS",
					".SRRRRRRRRRRS.",
					"..RRWWWWWWWR..",
					"..RWWYYYYWWR..",
					"..RWWYRRYYWR..",
					"..RRWWWWWWWR..",
					"..DDRRRRRRDD..",
					"...DDDDDDDD...",
					"..S..DDDD..S.."
				]), pal0, 2, true),
				_build_texture("enemy_drone_1", PackedStringArray([
					"..............",
					"SS...RRRR...SS",
					"SSRRRRRRRRRRSS",
					"..RRWWWWWWWR..",
					"..RWWYYYYWWR..",
					"..RWWYRRYYWR..",
					"..RRWWWWWWWR..",
					"..DDRRRRRRDD..",
					"...DDDDDDDD...",
					"....S....S...."
				]), pal0, 2, true)
			]
		1:
			var pal1: Dictionary = {
				"W": Color(1.0, 0.96, 0.84, 1.0),
				"O": Color(1.0, 0.54, 0.14, 1.0),
				"D": Color(0.64, 0.24, 0.08, 1.0),
				"R": Color(1.0, 0.20, 0.32, 1.0)
			}
			return [
				_build_texture("enemy_rusher_0", PackedStringArray([
					".WW........WW.",
					"..WWO....OWW..",
					"..OOOOOOOOOO..",
					".OOWWOOOOOWWO.",
					".OORROOOOOORO.",
					"OOOOOWWWOOOOOO",
					".DDDDDDDDDDDD.",
					"..DD.DDDD.DD..",
					".DD........DD."
				]), pal1, 2, true),
				_build_texture("enemy_rusher_1", PackedStringArray([
					"..WW......WW..",
					"..WWO....OWW..",
					"..OOOOOOOOOO..",
					".OOWWOOOOOWWO.",
					".OORROOOOOORO.",
					"OOOOWWWWWOOOOO",
					".DDDDDDDDDDDD.",
					"...DD.DD.DD...",
					"....DD..DD...."
				]), pal1, 2, true)
			]
		2:
			var pal2: Dictionary = {
				"W": Color(0.95, 0.90, 1.0, 1.0),
				"P": Color(0.66, 0.28, 0.98, 1.0),
				"D": Color(0.34, 0.14, 0.58, 1.0),
				"S": Color(0.46, 0.50, 0.68, 1.0),
				"C": Color(0.28, 0.96, 1.0, 1.0)
			}
			return [
				_build_texture("enemy_bastion_0", PackedStringArray([
					"..WW..........WW..",
					"..WWPPPPPPPPPPWW..",
					".SSPPPPPPPPPPPPSS.",
					"SSSPPPCCCCCCPPPSSS",
					"SSSPPCCWWWWCCPPSSS",
					"SSSPPPCCCCCCPPPSSS",
					"SSSDPPPPPPPPPPDSSS",
					"SSSDDDPPPPPPDDDSSS",
					".SSDDDDDDDDDDDDSS.",
					"...DDDD....DDDD...",
					"..SSSS......SSSS.."
				]), pal2, 2, true),
				_build_texture("enemy_bastion_1", PackedStringArray([
					"..WW..........WW..",
					".SSWPPPPPPPPPPWSS.",
					"SSSPPPPPPPPPPPPSSS",
					"SSSPPPCCCCCCPPPSSS",
					"SSSPPCCWWWWCCPPSSS",
					"SSSPPPCCCCCCPPPSSS",
					"SSSDPPPPPPPPPPDSSS",
					".SSDDDPPPPPPDDDSS.",
					"..SDDDDDDDDDDDDS..",
					"....DDDD..DDDD....",
					"...SSSS....SSSS..."
				]), pal2, 2, true)
			]
		3:
			var pal3: Dictionary = {
				"W": Color(0.92, 1.0, 0.92, 1.0),
				"G": Color(0.28, 0.96, 0.48, 1.0),
				"D": Color(0.12, 0.56, 0.32, 1.0),
				"Y": Color(0.98, 0.92, 0.28, 1.0)
			}
			return [
				_build_texture("enemy_splitter_0", PackedStringArray([
					"....GGGGGG....",
					"..GGWWGGGGGG..",
					".GGWWGGGGGGGG.",
					".GGGYYGGGGYYG.",
					"GGGGYYGGGGYYGG",
					"GGGGGGGGGGGGGG",
					"GDDDDGGGGDDDDG",
					".DDDDDDDDDDDD.",
					"..DDDD..DDDD.."
				]), pal3, 2, true),
				_build_texture("enemy_splitter_1", PackedStringArray([
					"..............",
					"...GGGGGGGG...",
					".GGWWGGGGGGGG.",
					"GGGWWGGGGGGGGG",
					"GGGGYYGGGGYYGG",
					"GGGGGGGGGGGGGG",
					"GDDDDDDDDDDDDG",
					".DDDDDDDDDDDD.",
					".DDD..DD..DDD."
				]), pal3, 2, true)
			]
		4:
			var pal4: Dictionary = {
				"W": Color(1.0, 1.0, 1.0, 1.0),
				"V": Color(0.86, 0.28, 0.96, 1.0),
				"D": Color(0.36, 0.12, 0.48, 1.0),
				"C": Color(0.30, 0.98, 0.92, 1.0),
				"G": Color(1.0, 0.84, 0.28, 1.0)
			}
			return [
				_build_texture("enemy_weaver_0", PackedStringArray([
					".....VVVV.....",
					"...VVVVVVVV...",
					"..VVDDDDDDVV..",
					"..VDCCDDCCDV..",
					"..VDDDDDDDDV..",
					".GGVVVVVVVVGG.",
					"..VVVVGGVVVV..",
					"...VVVVVVVV...",
					"...DD.VV.DD...",
					"..DD......DD.."
				]), pal4, 2, true),
				_build_texture("enemy_weaver_1", PackedStringArray([
					"....VVVVVV....",
					"...VVVVVVVV...",
					"..VVDDDDDDVV..",
					"..VDWWDDWWDV..",
					"..VDDDDDDDDV..",
					"GGGVVVVVVVVGGG",
					"..VVVVGGVVVV..",
					"...VVVVVVVV...",
					"....DD..DD....",
					"...CC....CC..."
				]), pal4, 2, true)
			]
		5:
			var pal5: Dictionary = {
				"W": Color(1.0, 1.0, 1.0, 1.0),
				"G": Color(0.38, 1.0, 0.56, 1.0),
				"D": Color(0.14, 0.62, 0.36, 1.0)
			}
			return [
				_build_texture("enemy_mite_0", PackedStringArray([
					"..GGGG..",
					".GWWGGG.",
					"GGWGGWGG",
					"GGGGGGGG",
					".DDDDDD."
				]), pal5, 2, true),
				_build_texture("enemy_mite_1", PackedStringArray([
					"........",
					".GGGGGG.",
					"GGWGGWGG",
					"GDDDDDDG",
					".DD..DD."
				]), pal5, 2, true)
			]
		7:
			var pal7: Dictionary = {
				"W": Color(1.0, 0.98, 0.78, 1.0),
				"Y": Color(1.0, 0.86, 0.20, 1.0),
				"O": Color(1.0, 0.44, 0.12, 1.0),
				"S": Color(0.36, 0.30, 0.32, 1.0),
				"D": Color(0.20, 0.14, 0.16, 1.0)
			}
			return [
				_build_texture("enemy_bomber_0", PackedStringArray([
					".OO........OO.",
					".SSOOSSSSOOSS.",
					".SSSSOOOOSSSS.",
					"SSSSDYYYYDSSSS",
					"SSSSDYWWYDSSSS",
					".SSSOOOOOOSSS.",
					".SDDOOOOOODDS.",
					"..DDDDDDDDDD..",
					"..SSS....SSS..",
					"..DDD....DDD.."
				]), pal7, 2, true),
				_build_texture("enemy_bomber_1", PackedStringArray([
					".YY........YY.",
					".SSOOSSSSOOSS.",
					"SSSSSOOOOSSSSS",
					"SSSSDWWWWYSSSS",
					"SSSSDYWWYDSSSS",
					".SSSOOOOOOSSS.",
					"..DDOOOOOODD..",
					"..DDDDDDDDDD..",
					"...SSS..SSS...",
					"...DDD..DDD..."
				]), pal7, 2, true)
			]
		8:
			var pal8: Dictionary = {
				"W": Color(1.0, 1.0, 1.0, 1.0),
				"S": Color(0.76, 0.82, 0.94, 1.0),
				"R": Color(1.0, 0.24, 0.34, 1.0),
				"O": Color(1.0, 0.62, 0.16, 1.0),
				"D": Color(0.26, 0.28, 0.40, 1.0)
			}
			return [
				_build_texture("enemy_saw_0", PackedStringArray([
					"......WW......",
					"..WW..SS..WW..",
					"...SSDDDDSS...",
					"....DRRRRD....",
					".WWSDRWWRDSWW.",
					"..SSDRWWRDSS..",
					"....DRRRRD....",
					"...SSDDDDSS...",
					"..WW..SS..WW..",
					"......WW......"
				]), pal8, 2, true),
				_build_texture("enemy_saw_1", PackedStringArray([
					"...WW....WW...",
					"....SS..SS....",
					".WW.SDDDDS.WW.",
					"..SSDRRRRDSS..",
					"....DRWWRD....",
					"....DRWWRD....",
					"..SSDRRRRDSS..",
					".WW.SDDDDS.WW.",
					"....SS..SS....",
					"...WW....WW..."
				]), pal8, 2, true)
			]
		9:
			var pal9: Dictionary = {
				"W": Color(1.0, 1.0, 1.0, 1.0),
				"C": Color(0.46, 0.98, 1.0, 1.0),
				"B": Color(0.20, 0.56, 0.88, 1.0),
				"D": Color(0.10, 0.24, 0.48, 1.0)
			}
			return [
				_build_texture("enemy_lich_0", PackedStringArray([
					"..C...CC...C..",
					"...CCCCCCCC...",
					"...BBBBBBBB...",
					"..BBDDDDDDBB..",
					"..BDWWDDWWDB..",
					"..BDDDDDDDDB..",
					".CBBBBBBBBBBC.",
					"..BBBBCCBBBB..",
					"...BBD..DBB...",
					"....C....C...."
				]), pal9, 2, true),
				_build_texture("enemy_lich_1", PackedStringArray([
					"...C..CC..C...",
					"...CCCCCCCC...",
					"..BBBBBBBBBB..",
					"..BBDDDDDDBB..",
					"..BDCCDDCCDB..",
					"..BDDDDDDDDB..",
					"CCBBBBBBBBBBCC",
					"..BBBBWWBBBB..",
					"....BB..BB....",
					"...C......C..."
				]), pal9, 2, true)
			]
		10:
			var pal10: Dictionary = {
				"W": Color(1.0, 1.0, 1.0, 1.0),
				"C": Color(0.38, 0.96, 0.96, 1.0),
				"M": Color(0.28, 0.68, 0.92, 1.0),
				"D": Color(0.14, 0.34, 0.58, 1.0),
				"Y": Color(1.0, 0.90, 0.32, 1.0)
			}
			return [
				_build_texture("enemy_prism_0", PackedStringArray([
					".....CCCC.....",
					"...CCWWWWCC...",
					"..CWWMMMMWWC..",
					".CWMDDDDDDMWC.",
					"CWMDDYYYYDDMWC",
					"CWMDDYWWYDDMWC",
					"CWMDDYYYYDDMWC",
					".CWMDDDDDDMWC.",
					"..CWWMMMMWWC..",
					"...CCDDDDCC...",
					".....DDDD....."
				]), pal10, 2, true),
				_build_texture("enemy_prism_1", PackedStringArray([
					".....WWWW.....",
					"...CCCCCCCC...",
					"..CMMWWWWMMC..",
					".CMDCCCCCCDMC.",
					"WWMDCCWWCCDMWW",
					"WWMDWWWWWWDMWW",
					"WWMDCCWWCCDMWW",
					".CMDCCCCCCDMC.",
					"..CMMDDDDMMC..",
					"...CCCCCCCC...",
					".....DDDD....."
				]), pal10, 2, true)
			]
		11:
			var pal11: Dictionary = {
				"W": Color(1.0, 0.92, 1.0, 1.0),
				"V": Color(0.92, 0.26, 0.96, 1.0),
				"P": Color(0.46, 0.18, 0.68, 1.0),
				"D": Color(0.18, 0.08, 0.30, 1.0),
				"R": Color(1.0, 0.24, 0.48, 1.0)
			}
			return [
				_build_texture("enemy_stalker_0", PackedStringArray([
					".VV........VV.",
					"..VVP....PVV..",
					"...PPPPPPPP...",
					"..PPDDDDDDPP..",
					"..PDRRDDWRDP..",
					".PPPDDDDDDPPP.",
					".PPPPVVVVPPPP.",
					"..PPDDDDDDPP..",
					"..PD..PP..DP..",
					".D..........D."
				]), pal11, 2, true),
				_build_texture("enemy_stalker_1", PackedStringArray([
					"..VV......VV..",
					"..VVP....PVV..",
					"...PPPPPPPP...",
					"..PPDDDDDDPP..",
					"..PDWWDDWWDP..",
					"PPPPDDDDDDPPPP",
					".PPPPVVVVPPPP.",
					"...PDDDDDDP...",
					"...D..PP..D...",
					".....D..D....."
				]), pal11, 2, true)
			]
		12:
			var pal12: Dictionary = {
				"W": Color(1.0, 1.0, 1.0, 1.0),
				"G": Color(0.32, 1.0, 0.56, 1.0),
				"Y": Color(1.0, 0.94, 0.28, 1.0),
				"S": Color(0.32, 0.54, 0.50, 1.0),
				"D": Color(0.14, 0.28, 0.26, 1.0)
			}
			return [
				_build_texture("enemy_storm_0", PackedStringArray([
					"..YY......YY..",
					"..GGSSSSSSGG..",
					".SSGGGGGGGGSS.",
					"SSGGWWWWWWGGSS",
					"SSGWYYWWYYWGSS",
					"SSGGWWWWWWGGSS",
					".SSDDDDDDDDSS.",
					"..DDDGGGGDDD..",
					"...GG....GG...",
					"..YY......YY.."
				]), pal12, 2, true),
				_build_texture("enemy_storm_1", PackedStringArray([
					".GG........GG.",
					"..YYSSSSSSYY..",
					".SSGGGGGGGGSS.",
					"SSGGWWWWWWGGSS",
					"SSGWWYYYYWWGSS",
					"SSGGWWWWWWGGSS",
					".SSDDDDDDDDSS.",
					"...DDGGGGDD...",
					"..YY......YY..",
					".GG........GG."
				]), pal12, 2, true)
			]
		13:
			var pal13: Dictionary = {
				"W": Color(1.0, 1.0, 1.0, 1.0),
				"B": Color(0.28, 0.62, 1.0, 1.0),
				"P": Color(0.62, 0.34, 1.0, 1.0),
				"D": Color(0.22, 0.14, 0.48, 1.0)
			}
			return [
				_build_texture("enemy_leech_0", PackedStringArray([
					"....PPPPPP....",
					"..PPBBBBBBPP..",
					".PBBWWWWWWBBP.",
					"PBBWBBWWBBWBBP",
					"PPPPBBBBBBPPPP",
					".DDDDPPPPDDDD.",
					"..DD..PP..DD..",
					".BB........BB.",
					"BB..........BB"
				]), pal13, 2, true),
				_build_texture("enemy_leech_1", PackedStringArray([
					"...PPPPPPPP...",
					"..PPBBBBBBPP..",
					".PBBWWWWWWBBP.",
					"PBBWWBBBBWWBBP",
					"PPPPBBBBBBPPPP",
					"..DDDPPPPDDD..",
					"...DD.BB.DD...",
					"..BB......BB..",
					"...BB....BB..."
				]), pal13, 2, true)
			]
		14:
			var pal14: Dictionary = {
				"W": Color(1.0, 1.0, 1.0, 1.0),
				"G": Color(1.0, 0.86, 0.28, 1.0),
				"C": Color(0.36, 0.98, 1.0, 1.0),
				"S": Color(0.76, 0.82, 0.94, 1.0),
				"D": Color(0.28, 0.32, 0.48, 1.0)
			}
			return [
				_build_texture("enemy_mirror_0", PackedStringArray([
					"CC....GG....CC",
					"CWS..GGGG..SWC",
					".CWSSSSSSSSWC.",
					"..SSDDDDDDSS..",
					"..SDCCWWCCDS..",
					".GSSGGGGGGSSG.",
					".GGSSSSSSSSGG.",
					"..SSDDDDDDSS..",
					"...DD....DD...",
					"..SSS....SSS.."
				]), pal14, 2, true),
				_build_texture("enemy_mirror_1", PackedStringArray([
					".CC...GG...CC.",
					".CWS.GGGG.SWC.",
					"..CWSSSSSSWC..",
					"..SSDDDDDDSS..",
					"..SDWWCCWWDS..",
					"GGSSGGGGGGSSGG",
					".GGSSSSSSSSGG.",
					"..SSDDDDDDSS..",
					"....DD..DD....",
					"...SSS..SSS..."
				]), pal14, 2, true)
			]
		15:
			var pal15: Dictionary = {
				"W": Color(1.0, 0.98, 0.88, 1.0),
				"G": Color(1.0, 0.82, 0.22, 1.0),
				"R": Color(0.98, 0.26, 0.44, 1.0),
				"P": Color(0.56, 0.20, 0.78, 1.0),
				"D": Color(0.24, 0.08, 0.36, 1.0)
			}
			return [
				_build_texture("enemy_grav_0", PackedStringArray([
					"....GGGGGG....",
					"..GGRRRRRRGG..",
					".GRRPPPPPPPRG.",
					"GRPPWWWWWWPPRG",
					"GRPWWRRRRWWPRG",
					"GRPPWWWWWWPPRG",
					".GRRPPPPPPPRG.",
					"..GGDDDDDDGG..",
					"...DD.GG.DD...",
					"....G....G...."
				]), pal15, 2, true),
				_build_texture("enemy_grav_1", PackedStringArray([
					"...GGGGGGGG...",
					"..GGRRRRRRGG..",
					".GRRPPPPPPPRG.",
					"GRPPWWWWWWPPRG",
					"GRPWRWWWWWRPRG",
					"GRPPWWWWWWPPRG",
					".GRRPPPPPPPRG.",
					"..DDDDDDDDDD..",
					"..GG..DD..GG..",
					"...G......G..."
				]), pal15, 2, true)
			]
		16:
			var pal16: Dictionary = {
				"W": Color(1.0, 0.98, 0.80, 1.0),
				"Y": Color(1.0, 0.86, 0.20, 1.0),
				"O": Color(1.0, 0.46, 0.12, 1.0),
				"R": Color(0.92, 0.20, 0.18, 1.0),
				"S": Color(0.38, 0.28, 0.28, 1.0),
				"D": Color(0.20, 0.12, 0.14, 1.0)
			}
			var m_boss0: PackedStringArray = PackedStringArray([
				"..OO....OO........OO....OO..",
				".OYYO..SSSSOO..OOSSSS..OYYO.",
				"OYYYYOSSSSSOOOOOOSSSSSOYYYYO",
				"SSSSSDOOOOOOSSSSOOOOOODSSSSS",
				"SSSSSDOOYYWWOOOOOOYYWWDOSSSS",
				".SSSSDOOOOOOSSSSOOOOOODSSSS.",
				"..DDSSSSSSSSYYYYSSSSSSSSDD..",
				".SSSSSSOOOYYYYYYYYOOOSSSSSS.",
				"SSSSSSOOYYWWWWWWWWYYOOSSSSSS",
				"SSSSSSOOYYWWYYYYWWYYOOSSSSSS",
				"SSSSSSOOYYWWWWWWWWYYOOSSSSSS",
				".SSSSSSOOOYYYYYYYYOOOSSSSSS.",
				"..DDSSSSSSSSRRRRSSSSSSSSDD..",
				"...DDDDDRRRRRRRRRRRRDDDDD...",
				"..SSSSDD..DDDDDDDD..DDSSSS..",
				"..OOOO......DDDD......OOOO.."
			])
			var m_boss1: PackedStringArray = PackedStringArray([
				".OYYO...OO........OO...OYYO.",
				"OYYYYO.SSSSOO..OOSSSS.OYYYYO",
				".OYYO.SSSSSOOOOOOSSSSS.OYYO.",
				"SSSSSDOOOOOOSSSSOOOOOODSSSSS",
				"SSSSSDOOWWYYOOOOOOWWYYDOSSSS",
				".SSSSDOOOOOOSSSSOOOOOODSSSS.",
				"..DDSSSSSSSSYYYYSSSSSSSSDD..",
				"SSSSSSSOOOYYYYYYYYOOOSSSSSSS",
				"SSSSSSOOYYWWWRRRRWWYOOSSSSSS",
				"SSSSSSOOYYWRWWWWWRWYOOSSSSSS",
				"SSSSSSOOYYWWWRRRRWWYOOSSSSSS",
				"SSSSSSSOOOYYYYYYYYOOOSSSSSSS",
				"..DDSSSSSSSSRRRRSSSSSSSSDD..",
				"...DDDDDRRRRRRRRRRRRDDDDD...",
				"...SSSSD..DDDDDDDD..DSSSS...",
				"...YYYY.....DDDD.....YYYY..."
			])
			return [
				_build_texture("enemy_magma_boss_0", m_boss0, pal16, 3, true),
				_build_texture("enemy_magma_boss_1", m_boss1, pal16, 3, true)
			]
		17:
			var pal17: Dictionary = {
				"W": Color(1.0, 1.0, 1.0, 1.0),
				"G": Color(1.0, 0.88, 0.26, 1.0),
				"C": Color(0.32, 0.98, 1.0, 1.0),
				"R": Color(1.0, 0.26, 0.52, 1.0),
				"P": Color(0.68, 0.32, 1.0, 1.0),
				"D": Color(0.24, 0.14, 0.44, 1.0)
			}
			var s_boss0: PackedStringArray = PackedStringArray([
				"GG..CC......GGGG......CC..GG",
				"GGWWCC....GGWWWWGG....CCWWGG",
				".GGGCCC..GWWCCCCWWG..CCCGGG.",
				".GGGGPPPGWWCRRRRCWWGPPPGGGG.",
				"..GGGPPPGWCRWWWWRCWGPPPGGG..",
				"...GGPPPGWWCRRRRCWWGPPPGG...",
				"....GPPPPGGGGWWGGGGPPPPG....",
				"..CCPPPPGGGGWWWWGGGGPPPPCC..",
				".CCWWPPPGGWWCCCCCCWWGGPPWWC.",
				"CCWWWPPPGWWCCWWWWCCWWGPPWWWC",
				".CCWWPPPGGWWCCCCCCWWGGPPWWC.",
				"..CCPPPPGGGGWWWWGGGGPPPPCC..",
				"....DDDDPPPPGGGGPPPPDDDD....",
				".....DDDDDPPPPPPPPDDDDD.....",
				"....GG..DDD......DDD..GG....",
				"...GG..................GG..."
			])
			var s_boss1: PackedStringArray = PackedStringArray([
				".GG.CC......GGGG......CC.GG.",
				"GGGWWCC...GGWWWWGG...CCWWGGG",
				"GGGGCCC..GWWCCCCWWG..CCCGGGG",
				".GGGGPPPGWWCRRRRCWWGPPPGGGG.",
				"..GGGPPPGWCRWWWWRCWGPPPGGG..",
				"..GGGPPPGWWCRRRRCWWGPPPGGG..",
				"...GGPPPPGGGGWWGGGGPPPPGG...",
				".CCWWPPPPGGGGWWWWGGGGPPPPWWC",
				"CCWWWPPPGGWWRRRRWWGGPPPWWWWC",
				".CCWWPPPGWWRWWWWWRWWGPPWWWC.",
				"CCWWWPPPGGWWRRRRWWGGPPPWWWWC",
				".CCWWPPPPGGGGWWWWGGGGPPPPWWC",
				"....DDDDPPPPGGGGPPPPDDDD....",
				".....DDDDDPPPPPPPPDDDDD.....",
				"...CC...DDD......DDD...CC...",
				"..CC....................CC.."
			])
			return [
				_build_texture("enemy_omega_boss_0", s_boss0, pal17, 3, true),
				_build_texture("enemy_omega_boss_1", s_boss1, pal17, 3, true)
			]
		18:
			var pal18: Dictionary = {
				"W": Color(1.0, 1.0, 1.0, 1.0),
				"C": Color(0.46, 0.98, 1.0, 1.0),
				"B": Color(0.24, 0.68, 0.96, 1.0),
				"M": Color(0.56, 0.88, 1.0, 1.0),
				"D": Color(0.12, 0.28, 0.56, 1.0),
				"Y": Color(1.0, 0.92, 0.36, 1.0)
			}
			var c_boss0: PackedStringArray = PackedStringArray([
				"..CC....CC...WW...CC....CC..",
				".CWWC..CMMC.CWWC.CMMC..CWWC.",
				"CCWWCCCCMMCCWWWWCCMMCCCCWWCC",
				".CCCBBBBMMMMCCCCMMMMBBBBCCC.",
				"..BBBBDDWWWWBBBBWWWWDDBBBB..",
				"..BBDDDDCYYCDDDDCYYCDDDDBB..",
				"..DDDDBBBBBCCCCCCBBBBBDDDD..",
				".CCBBBBCCCCWWWWWWCCCCBBBBCC.",
				"CCWWBBCCWWWCCCCCCWWWCCBBWWCC",
				"CWWWBBCCWWCYYYYYYCWWCCBBWWWC",
				"CCWWBBCCWWWCCCCCCWWWCCBBWWCC",
				".CCBBBBCCCCWWWWWWCCCCBBBBCC.",
				"..DDDDBBBBBCCCCCCBBBBBDDDD..",
				"...DDDDDDBBBBBBBBBBDDDDDD...",
				"..CCCCDD..DDDDDDDD..DDCCCC..",
				"..CC........DDDD........CC.."
			])
			var c_boss1: PackedStringArray = PackedStringArray([
				".CWWC...CC...WW...CC...CWWC.",
				"CCWWCC.CMMC.CWWC.CMMC.CCWWCC",
				".CCCC.CCMMCCWWWWCCMMCC.CCCC.",
				".CCCBBBBMMMMCCCCMMMMBBBBCCC.",
				"..BBBBDDYYYYBBBBYYYYDDBBBB..",
				"..BBDDDDCWWCDDDDCWWCDDDDBB..",
				"..DDDDBBBBBCCCCCCBBBBBDDDD..",
				"CCCBBBBCCCCWWWWWWCCCCBBBBCCC",
				"CWWWBBCCWWWYYYYYYWWWCCBBWWWC",
				"CCWWBBCCWWYWWWWWWYWWCCBBWWCC",
				"CWWWBBCCWWWYYYYYYWWWCCBBWWWC",
				"CCCBBBBCCCCWWWWWWCCCCBBBBCCC",
				"..DDDDBBBBBCCCCCCBBBBBDDDD..",
				"...DDDDDDBBBBBBBBBBDDDDDD...",
				"...CCCDD..DDDDDDDD..DDCCC...",
				"...WW.......DDDD.......WW..."
			])
			return [
				_build_texture("enemy_cryo_boss_0", c_boss0, pal18, 3, true),
				_build_texture("enemy_cryo_boss_1", c_boss1, pal18, 3, true)
			]
		19:
			var pal19: Dictionary = {
				"W": Color(1.0, 1.0, 1.0, 1.0),
				"G": Color(0.32, 1.0, 0.58, 1.0),
				"Y": Color(1.0, 0.92, 0.26, 1.0),
				"C": Color(0.28, 0.96, 1.0, 1.0),
				"S": Color(0.26, 0.46, 0.44, 1.0),
				"D": Color(0.12, 0.24, 0.22, 1.0)
			}
			var t_boss0: PackedStringArray = PackedStringArray([
				"YY..GG......YYYY......GG..YY",
				"YYWWGG....GGWWWWGG....GGWWYY",
				".YYYGGG..GWWGGGGWWG..GGGYYY.",
				"SSSSGGGGSSGGGGGGGGSSGGGGSSSS",
				"SSSSDGGYYYYSSSSSSYYYYGGDSSSS",
				".SSSDGGGGGGSSSSSSGGGGGGDSSS.",
				"..DDSSSSSSCCYYYYCCSSSSSSDD..",
				".SSSSGGGCCWWWWWWWWCCGGGSSSS.",
				"SSSSGGCCWWYYYYYYYYWWCCGGSSSS",
				"SSSSGGCCWWYYWWWWYYWWCCGGSSSS",
				"SSSSGGCCWWYYYYYYYYWWCCGGSSSS",
				".SSSSGGGCCWWWWWWWWCCGGGSSSS.",
				"..DDSSSSSSGGGGGGGGSSSSSSDD..",
				"...DDDDDSSSSSSSSSSSSDDDDD...",
				"..GGGGDD..DDDDDDDD..DDGGGG..",
				"..YYYY......DDDD......YYYY.."
			])
			var t_boss1: PackedStringArray = PackedStringArray([
				".YY.GG......YYYY......GG.YY.",
				"YYYWWGG...GGWWWWGG...GGWWYYY",
				"YYYYGGG..GWWGGGGWWG..GGGYYYY",
				"SSSSGGGGSSGGGGGGGGSSGGGGSSSS",
				"SSSSDGGWWWWSSSSSSWWWWGGDSSSS",
				".SSSDGGGGGGSSSSSSGGGGGGDSSS.",
				"..DDSSSSSSCCYYYYCCSSSSSSDD..",
				"SSSSSGGGCCWWWWWWWWCCGGGSSSSS",
				"SSSSGGCCWWCCCCCCCCWWCCGGSSSS",
				"SSSSGGCCWWCCWWWWCCWWCCGGSSSS",
				"SSSSGGCCWWCCCCCCCCWWCCGGSSSS",
				"SSSSSGGGCCWWWWWWWWCCGGGSSSSS",
				"..DDSSSSSSGGGGGGGGSSSSSSDD..",
				"...DDDDDSSSSSSSSSSSSDDDDD...",
				"...GGGDD..DDDDDDDD..DDGGG...",
				"...CCC......DDDD......CCC..."
			])
			return [
				_build_texture("enemy_tesla_boss_0", t_boss0, pal19, 3, true),
				_build_texture("enemy_tesla_boss_1", t_boss1, pal19, 3, true)
			]
		20:
			var pal20: Dictionary = {
				"W": Color(1.0, 0.96, 0.92, 1.0),
				"R": Color(1.0, 0.18, 0.44, 1.0),
				"G": Color(1.0, 0.84, 0.24, 1.0),
				"P": Color(0.56, 0.14, 0.42, 1.0),
				"D": Color(0.14, 0.06, 0.18, 1.0),
				"C": Color(0.32, 0.98, 0.92, 1.0)
			}
			var r_boss0: PackedStringArray = PackedStringArray([
				"RRRR....GG........GG....RRRR",
				"RWWWR..GPGG..GG..GGPG..RWWWR",
				"RRGGRR..PPPPWWWWPPPP..RRGGRR",
				".RR..G..PPDWWWWWWDPP..G..RR.",
				".....G..PDWRRDDWRRDP..G.....",
				"....GG.PPDDWWWWWWDDPP.GG....",
				"...GGPPPPDDDGGGGDDDPPPPGG...",
				"..RRRRPPPDDGWWWWGDDPPPRRRR..",
				".RWWWWRPPDGWRRRRWGDPPRWWWWR.",
				"RRG..GRPPDGWRCCRWGDPRG..GRR.",
				"R.....GPPDDGWWWWGDDPPG.....R",
				"......GPPPDDDGGDDDPPPG......",
				".......DDDDDPPPPDDDDD.......",
				"......DD.DDDPPPPDDD.DD......",
				".....DD....DD..DD....DD.....",
				"....RR................RR...."
			])
			var r_boss1: PackedStringArray = PackedStringArray([
				".RRRR...GG........GG...RRRR.",
				"RRWWWR.GPGG..GG..GGPG.RWWWRR",
				".RRGGRR.PPPPWWWWPPPP.RRGGRR.",
				"..RR.G..PPDWWWWWWDPP..G.RR..",
				".....G..PDWCCDDWCCDP..G.....",
				"...GGG.PPDDWWWWWWDDPP.GGG...",
				"..GGGPPPPDDDGGGGDDDPPPPGGG..",
				".RRRRRPPPDDGWWWWGDDPPPRRRRR.",
				"RRWWWWRPPDGWRRRRWGDPPRWWWWRR",
				"RRG...GPPDGWRWWWRWGDPRG...GR",
				".......PPDDGWWWWGDDPP.......",
				".......PPPDDDGGDDDPPP.......",
				"......DDDDDDPPPPDDDDDD......",
				".....DD..DDDPPPPDDD..DD.....",
				"....RR.....DD..DD.....RR....",
				"...RR..................RR..."
			])
			return [
				_build_texture("enemy_reaper_boss_0", r_boss0, pal20, 3, true),
				_build_texture("enemy_reaper_boss_1", r_boss1, pal20, 3, true)
			]
		21:
			var pal21: Dictionary = {
				"W": Color(1.0, 1.0, 1.0, 1.0),
				"G": Color(1.0, 0.88, 0.26, 1.0),
				"M": Color(1.0, 0.34, 0.82, 1.0),
				"C": Color(0.28, 0.96, 1.0, 1.0),
				"P": Color(0.48, 0.20, 0.82, 1.0),
				"D": Color(0.08, 0.03, 0.14, 1.0)
			}
			var e_boss0: PackedStringArray = PackedStringArray([
				"..GG..MM....GGGG....MM..GG..",
				".GWWGMMCC..GWWWWG..CCMMGWWG.",
				"GGWWGMCCCGWWMMMMWWGCCCMGWWGG",
				".GGGPPPGGWWMDDDDMWWGGPPPGGG.",
				"..GPPPPGWWMDDWWDDMWWGPPPPG..",
				".CCPPPPGGWWMDDDDMWWGGPPPPCC.",
				"CWWCPPPGGGGMMMMMMGGGGPPPCWWC",
				"CWWCPPGMMMMCCCCCCMMMMGPPCWWC",
				"CCCMPPGMCCWWDDDDWWCCMGPPMCCC",
				"CCCMPPGMCCWDDDDDDWCCMGPPMCCC",
				"CWWCPPGMCCWWDDDDWWCCMGPPWWWC",
				"CWWCPPGMMMMCCCCCCMMMMGPPCWWC",
				".CCPPPPGGGGMMMMMMGGGGPPPPCC.",
				"..GPPPPDDDDPPPPPPDDDDPPPPG..",
				"...GGG..DDDDPPPPDDDD..GGG...",
				"..MM......GG....GG......MM.."
			])
			var e_boss1: PackedStringArray = PackedStringArray([
				".GWWG.MM....GGGG....MM.GWWG.",
				"GGWWGMMCC..GWWWWG..CCMMGWWGG",
				".GGGGMCCCGWWCCCCWWGCCCMGGGG.",
				"..GGPPPGGWWMDDDDMWWGGPPPGG..",
				".CCPPPPGWWMDDCCDDMWWGPPPPCC.",
				"CWWCPPPGGWWMDDDDMWWGGPPPCWWC",
				"CWWCPPPGGGGMMMMMMGGGGPPPCWWC",
				"CCCMPPGMMMMGGGGGGMMMMGPPMCCC",
				"MMMMPPGMGGWWDDDDWWGGMGPPMMMM",
				"MMMMPPGMGGWDDDDDDWGGMGPPMMMM",
				"CCCMPPGMGGWWDDDDWWGGMGPPMCCC",
				"CWWCPPGMMMMGGGGGGMMMMGPPCWWC",
				"CWWCPPPGGGGMMMMMMGGGGPPPCWWC",
				"..CPPPPDDDDPPPPPPDDDDPPPPC..",
				"...GGG..DDDDPPPPDDDD..GGG...",
				"...CC.....MM....MM.....CC..."
			])
			return [
				_build_texture("enemy_eclipse_boss_0", e_boss0, pal21, 3, true),
				_build_texture("enemy_eclipse_boss_1", e_boss1, pal21, 3, true)
			]
		22:
			var pal22: Dictionary = {
				"W": Color(1.0, 1.0, 1.0, 1.0),
				"C": Color(0.22, 0.96, 1.0, 1.0),
				"M": Color(1.0, 0.24, 0.76, 1.0),
				"G": Color(1.0, 0.90, 0.28, 1.0),
				"B": Color(0.16, 0.44, 0.88, 1.0),
				"D": Color(0.06, 0.08, 0.18, 1.0)
			}
			var c_boss0: PackedStringArray = PackedStringArray([
				"..CC....MM........MM....CC..",
				".CWWC..CMMC..GG..CMMC..CWWC.",
				"CCWWCCCMWWMCGWWGCMWWMCCCWWCC",
				".CCCCBBDMMMMCCCCMMMMDBBCCCC.",
				"..BBBDDDCCCCCCCCCCCCDDDBBB..",
				".CBBBDDCWWWWWWWWWWWWCDDBBBC.",
				"CCWWBBDCCWMMMMMMMMWCCDBBWWCC",
				"CCWWBBDDCCCCCCCCCCCCDDBBWWCC",
				".CCCCBBGGCCCCGGCCCCGGBBCCCC.",
				"..BBBBGGCCWWGGGGWWCCGGBBBB..",
				"..BBBBGGCCWWGWWGWWCCGGBBBB..",
				"..BBBBGGCCWWGGGGWWCCGGBBBB..",
				"...DDDDBBCCCCCCCCCCBBDDDD...",
				"....DDDBBBBMMMMMMBBBBDDD....",
				"...CC..DDD..DDDD..DDD..CC...",
				"..CC........C..C........CC.."
			])
			var c_boss1: PackedStringArray = PackedStringArray([
				".CWWC...MM........MM...CWWC.",
				"CCWWCC.CMMC..GG..CMMC.CCWWCC",
				".CCCCBCMWWMCGWWGCMWWMCBCCCC.",
				"..BBBBBDMMMMCCCCMMMMDBBBBB..",
				".CBBBDDDCCCCCCCCCCCCDDDBBBC.",
				"CCWWBDDCWWWWWWWWWWWWCDDBWWCC",
				"CCWWBBDCCWGGGGGGGGWCCDBBWWCC",
				".CCCCBDDCCCCCCCCCCCCDDBCCCC.",
				"..BBBBGGGCCCCMMCCCCGGGBBBB..",
				"..BBBBGGCCWWMMMMWWCCGGBBBB..",
				".CBBBBGGCCWWMCCMWWCCGGBBBBC.",
				"..BBBBGGCCWWMMMMWWCCGGBBBB..",
				"...DDDDBBCCCCCCCCCCBBDDDD...",
				"....DDDBBBBCCCCCCBBBBDDD....",
				"..CC...DDD..DDDD..DDD...CC..",
				"...CC.......M..M.......CC..."
			])
			return [
				_build_texture("enemy_cyber_boss_0", c_boss0, pal22, 3, true),
				_build_texture("enemy_cyber_boss_1", c_boss1, pal22, 3, true)
			]
		23:
			var pal23: Dictionary = {
				"W": Color(1.0, 1.0, 1.0, 1.0),
				"G": Color(1.0, 0.90, 0.32, 1.0),
				"C": Color(0.24, 0.98, 1.0, 1.0),
				"M": Color(1.0, 0.22, 0.72, 1.0),
				"R": Color(1.0, 0.18, 0.34, 1.0),
				"V": Color(0.52, 0.16, 0.94, 1.0),
				"D": Color(0.06, 0.02, 0.12, 1.0)
			}
			var o_boss0: PackedStringArray = PackedStringArray([
				".............GGWWGG.............",
				"..CC........GWWMMWWG........CC..",
				".CWWCC.....GWMDDDDMWG.....CCWWC.",
				"CCWWMMCC..GWMDWRRWDMWG..CCMMWWCC",
				"CWMMVVMMCGWMDWRWWRWDMWGCMMVVMMWC",
				".CMVVVVMGGMMDWWRRWWDMMGGMVVVVMC.",
				"..CCVVVVGGGGGMMMMMMGGGGGVVVVCC..",
				"....GGVVVGGGGCCCCCCGGGGVVVGG....",
				".GGG..GGGGCCWWWWWWWWCCGGGG..GGG.",
				"GWWWG.GGCCWWWWMMMMWWWWCCGG.GWWWG",
				"GWMMWGGGCWWWMMRRRRMMWWWCGGGWMMWG",
				"CCMMVVGGCWWMMRWDDWRMMWWCGGVVMMCC",
				"CCMMVVGGCWWMMRWDDWRMMWWCGGVVMMCC",
				"GWMMWGGGCWWWMMRRRRMMWWWCGGGWMMWG",
				"GWWWG.GGCCWWWWMMMMWWWWCCGG.GWWWG",
				".GGG..GGGGCCWWWWWWWWCCGGGG..GGG.",
				"....CCVVVGGGGCCCCCCGGGGVVVCC....",
				"..CCWWVVVVGGGGMMMMGGGGVVVVWWCC..",
				".CWWMMVVV..GGGVVVVGGG..VVVMMWWC.",
				"CCWWMVCC....GGVDDVGG....CCVMWWCC",
				".CCC........CGWDDWGC........CCC.",
				".............GWWWWG............."
			])
			var o_boss1: PackedStringArray = PackedStringArray([
				"............GGWWWWGG............",
				"CCWWCC......GWMMMMWG......CCWWCC",
				"CWWMMCC....GWMDDDDMWG....CCMMWWC",
				".CMMVVCC..GWMDWCCWDMWG..CCVVMMC.",
				"..CVVVVMCGWMDWCWWCWDMWGCMVVVVC..",
				"...CCVVVGGMMDWWCCWWDMMGGVVVCC...",
				".GG..VVVGGGGGCCCCCCGGGGGVVV..GG.",
				"GWWG..GGGGGGMMMMMMMMGGGGGG..GWWG",
				"GWWWG.GGGGCCWWWWWWWWCCGGGG.GWWWG",
				"CCMMGGGGCCWWWWGGGGWWWWCCGGGGMMCC",
				".CMMVVGGCWWWGGCRRCGGWWWCGGVVMMC.",
				"..CCVVGGCWWGCRWDDWRCGWWCGGVVCC..",
				"..CCVVGGCWWGCRWDDWRCGWWCGGVVCC..",
				".CMMVVGGCWWWGGCRRCGGWWWCGGVVMMC.",
				"CCMMGGGGCCWWWWGGGGWWWWCCGGGGMMCC",
				"GWWWG.GGGGCCWWWWWWWWCCGGGG.GWWWG",
				"GWWG..GGGGGGMMMMMMMMGGGGGG..GWWG",
				".CC..VVVGGGGGGGGGGGGGGGGVVV..CC.",
				"CCWWMMVVV..GGGMMMMGGG..VVVMMWWCC",
				".CWWMMCC....GGVDDVGG....CCMMWWC.",
				"..CCCC......CGWWWWGC......CCCC..",
				"............GGWWWWGG............"
			])
			return [
				_build_texture("enemy_oblivion_boss_0", o_boss0, pal23, 3, true),
				_build_texture("enemy_oblivion_boss_1", o_boss1, pal23, 3, true)
			]
		24:
			var pal24: Dictionary = {
				"W": Color(1.0, 1.0, 1.0, 1.0),
				"L": Color(0.62, 1.0, 0.22, 1.0),
				"G": Color(0.22, 0.78, 0.26, 1.0),
				"D": Color(0.08, 0.26, 0.12, 1.0),
				"P": Color(0.76, 0.28, 0.92, 1.0),
				"Y": Color(1.0, 0.92, 0.24, 1.0)
			}
			var h_boss0: PackedStringArray = PackedStringArray([
				"..LL....LL........LL....LL..",
				".LWWL..LGGLL....LLGGL..LWWL.",
				"LGGYYLLGGGGGG..GGGGGGLYYGGL.",
				"LGDDYYGGGGLLGGGGLLGGGGYYDDGL",
				".GGGGGGG..GLLLLLLG..GGGGGGG.",
				"...GGGG..GLWWWWWWLG..GGGG...",
				"....GGG.GLWWPPPPWWLG.GGG....",
				"..LLGGGGGLWPYYYYPWLG.GGGLL..",
				".LWWGGGGGGWPYDDYPWGGGGGGWWL.",
				".LGGGGDDGGWWPPPPWWGGDDGGGGL.",
				"..GGGDDDDGLLLLLLLLGDDDDGGG..",
				"...GGDDDDGGGGGGGGGGDDDDGG...",
				"..LLGGDDDDDDDDDDDDDDDDGGLL..",
				"..LWWGG..GGDDDDDDGG..GGWWL..",
				"...LLL....LL....LL....LLL..."
			])
			var h_boss1: PackedStringArray = PackedStringArray([
				".LLL....LL........LL....LLL.",
				"LWWGL..LGGLL....LLGGL..LGWWL",
				"LGGYYLLGGGGGG..GGGGGGLYYGGL.",
				".GDDYYGGGGLLGGGGLLGGGGYYDDG.",
				"..GGGGGG..GLLLLLLG..GGGGGG..",
				"...GGGG..GLWWWWWWLG..GGGG...",
				"..LLGGG.GLWWPPPPWWLG.GGGLL..",
				".LWWGGGGGLWPYYYYPWLGGGGGWWL.",
				".LGGGGGGGGWPYWWYPWGGGGGGGGL.",
				"..GGGDDDGGWWPPPPWWGGDDDGGG..",
				"...GGDDDDGLLLLLLLLGDDDDGG...",
				"...GGGDDDDGGGGGGGGDDDDGGG...",
				"...LLGGDDDDDDDDDDDDDDGGLL...",
				"....LLL..GGDDDDDDGG..LLL....",
				"..........LL....LL.........."
			])
			return [
				_build_texture("enemy_hydra_boss_0", h_boss0, pal24, 3, true),
				_build_texture("enemy_hydra_boss_1", h_boss1, pal24, 3, true)
			]
		25:
			var pal25: Dictionary = {
				"W": Color(1.0, 1.0, 1.0, 1.0),
				"Y": Color(1.0, 0.92, 0.28, 1.0),
				"O": Color(1.0, 0.56, 0.14, 1.0),
				"R": Color(0.96, 0.22, 0.24, 1.0),
				"D": Color(0.32, 0.08, 0.08, 1.0),
				"C": Color(0.36, 0.96, 1.0, 1.0)
			}
			var p_boss0: PackedStringArray = PackedStringArray([
				"YY..........YYYY..........YY",
				"WYY........YYWWYY........YYW",
				"OWYY..RR..YYWWWWYY..RR..YYWO",
				"ROWYYRYYR.YWWCCWWY.RYYRYYWOR",
				".ROWWYYYYYYWCCCCWYYYYYYWWOR.",
				"..ROOWWYYYYYYYYYYYYYYWWOOR..",
				"...RROOWWWYYYYYYYYWWWOORR...",
				"....RRROOWWWWWWWWWWOORRR....",
				".....DDRROOWYYYYWOORRDD.....",
				"......DDDRROYYYYOORRDDD.....",
				".....RROO..OYYYYO..OORR.....",
				"....RYYO....YYYY....OYYR....",
				"...RYWO.....YWWY.....OWYR...",
				"....RR.......YY.......RR...."
			])
			var p_boss1: PackedStringArray = PackedStringArray([
				"............YYYY............",
				"...........YYWWYY...........",
				"..YY..RR..YYWWWWYY..RR..YY..",
				".YWYYRYYR.YWWCCWWY.RYYRYYWY.",
				"OYWWYYYYYYYWCCCCWYYYYYYYWYYO",
				"ROOWWWYYYYYYYYYYYYYYYYWWWOOR",
				".RROOOWWWWYYYYYYYYWWWWOOORR.",
				"..RRROOOOWWWWWWWWWWOOOORRR..",
				"...DDDRROOWYYYYYYWOORRDD....",
				".....DDDRROOYYYYOORRDDD.....",
				"....RYYOO..OYYYYO..OOYYR....",
				"...RYWOO....YYYY....OOWYR...",
				"..RR........YWWY........RR..",
				".............YY............."
			])
			return [
				_build_texture("enemy_phoenix_boss_0", p_boss0, pal25, 3, true),
				_build_texture("enemy_phoenix_boss_1", p_boss1, pal25, 3, true)
			]
		26:
			var pal26: Dictionary = {
				"W": Color(1.0, 1.0, 1.0, 1.0),
				"C": Color(0.22, 1.0, 0.86, 1.0),
				"T": Color(0.12, 0.62, 0.68, 1.0),
				"B": Color(0.10, 0.30, 0.48, 1.0),
				"D": Color(0.05, 0.12, 0.24, 1.0),
				"M": Color(0.96, 0.30, 0.78, 1.0)
			}
			var k_boss0: PackedStringArray = PackedStringArray([
				"........CCCCWWWWCCCC........",
				"......CCTTTTTTTTTTTTCC......",
				"....CCTTTBBBBBBBBBBTTTCC....",
				"...CCTTBBBBCCCCCCBBBBTTCC...",
				"..CCTTBBBCCWWWWWWCCBBBTTCC..",
				"..CTTTBBCCWWMMMMWWCCBBTTTC..",
				"..CTTTBBCCWMWDDWMWCCBBTTTC..",
				"...CTTBBBCCWWMMWWCCBBBTTC...",
				"..CCDDDDTTTTTTTTTTTTDDDDCC..",
				".CCWTTTDDDDDDDDDDDDDDTTTWC..",
				"CCWWTT..CC..TTTT..CC..TTWWCC",
				"CTTTT..CC...TTTT...CC..TTTTC",
				".CC...CC....CCCC....CC...CC.",
				".....CC.....CWWC.....CC.....",
				"....CC.......CC.......CC...."
			])
			var k_boss1: PackedStringArray = PackedStringArray([
				"........CCCCWWWWCCCC........",
				"......CCTTTTTTTTTTTTCC......",
				"....CCTTTBBBBBBBBBBTTTCC....",
				"...CCTTBBBBCCCCCCBBBBTTCC...",
				"..CCTTBBBCCWWWWWWCCBBBTTCC..",
				"..CTTTBBCCWWMMMMWWCCBBTTTC..",
				"..CTTTBBCCWMWWWMWWCCBBTTTC..",
				"...CTTBBBCCWWMMWWCCBBBTTC...",
				"..CCDDDDTTTTTTTTTTTTDDDDCC..",
				"CCWWTTTDDDDDDDDDDDDDDTTTWWCC",
				"CTTT..CCCC..TTTT..CCCC..TTTC",
				".CC..CC.....TTTT.....CC..CC.",
				"....CC......CCCC......CC....",
				"...CC.......CWWC.......CC...",
				".............CC............."
			])
			return [
				_build_texture("enemy_kraken_boss_0", k_boss0, pal26, 3, true),
				_build_texture("enemy_kraken_boss_1", k_boss1, pal26, 3, true)
			]
		_:
			var pal_b: Dictionary = {
				"W": Color(1.0, 1.0, 1.0, 1.0),
				"G": Color(1.0, 0.84, 0.24, 1.0),
				"R": Color(1.0, 0.22, 0.38, 1.0),
				"P": Color(0.58, 0.22, 0.88, 1.0),
				"D": Color(0.24, 0.12, 0.38, 1.0),
				"S": Color(0.42, 0.48, 0.66, 1.0),
				"C": Color(0.24, 0.96, 1.0, 1.0)
			}
			var boss0: PackedStringArray = PackedStringArray([
				"..GG....GG........GG....GG..",
				".GGS..GGPPGG....GGPPGG..SGG.",
				"GGSS.GPPPPPPGGGGPPPPPPG.SSGG",
				"SSSSDPRRRRRRPPPPRRRRRRPDSSSS",
				"SSSSDPPRWWWRPPPPRWWWRPPDSSSS",
				".SSSDPPRRRRRPPPPRRRRRPPDSSS.",
				"..DDPPPPPPPPGGGGPPPPPPPPDD..",
				".SSSPPPPGGGGWWWWGGGGPPPPSSS.",
				"SSSSPPPGGWWCCCCCCWWGGPPPSSSS",
				"SSSSPPPGWWCCCCCCCCWWGPPPSSSS",
				"SSSSPPPGGWWCCCCCCWWGGPPPSSSS",
				".SSSPPPPGGGGWWWWGGGGPPPPSSS.",
				"..DDPPPPPPPPGGGGPPPPPPPPDD..",
				"...DDDDDPPPPPPPPPPPPDDDDD...",
				"..SSSDDD..DDDDDDDD..DDDSSS..",
				"..SSS......SS..SS......SSS.."
			])
			var boss1: PackedStringArray = PackedStringArray([
				"..GG....GG........GG....GG..",
				"GGSS..GGPPGG....GGPPGG..SSGG",
				"GSSS.GPPPPPPGGGGPPPPPPG.SSSG",
				"SSSSDPRRRRRRPPPPRRRRRRPDSSSS",
				"SSSSDPPRWWWRPPPPRWWWRPPDSSSS",
				".SSSDPPRRRRRPPPPRRRRRPPDSSS.",
				"..DDPPPPPPPPGGGGPPPPPPPPDD..",
				"SSSSPPPPGGGGWWWWGGGGPPPPSSSS",
				"SSSSPPPGGWWWRRRRWWGGPPPSSSS.",
				"SSSSPPPGWWWRWWWWWRWWGPPPSSSS",
				"SSSSPPPGGWWWRRRRWWGGPPPSSSS.",
				"SSSSPPPPGGGGWWWWGGGGPPPPSSSS",
				"..DDPPPPPPPPGGGGPPPPPPPPDD..",
				"...DDDDDPPPPPPPPPPPPDDDDD...",
				"...SSSDD..DDDDDDDD..DDSSS...",
				"....SS.....SS..SS.....SS...."
			])
			return [
				_build_texture("enemy_boss_0", boss0, pal_b, 3, true),
				_build_texture("enemy_boss_1", boss1, pal_b, 3, true)
			]

func get_particle_tex(kind: String) -> ImageTexture:
	var key: String = "part_" + kind
	var pal: Dictionary = {"W": Color(1.0, 1.0, 1.0, 1.0)}
	match kind:
		"star":
			return _build_texture(key, PackedStringArray([
				"..W..",
				"..W..",
				"WWWWW",
				"..W..",
				"..W.."
			]), pal, 2, false)
		"plus":
			return _build_texture(key, PackedStringArray([
				".WW.",
				"WWWW",
				"WWWW",
				".WW."
			]), pal, 2, false)
		"ring_spark":
			return _build_texture(key, PackedStringArray([
				".WWW.",
				"W...W",
				"W...W",
				"W...W",
				".WWW."
			]), pal, 2, false)
		_:
			return _build_texture(key, PackedStringArray([
				"WWW",
				"WWW",
				"WWW"
			]), pal, 2, false)

func get_decal_tex(scorch: bool) -> ImageTexture:
	var key: String = "decal_scorch" if scorch else "decal_rubble"
	if scorch:
		var s_pal: Dictionary = {
			"D": Color(0.03, 0.03, 0.06, 0.65),
			"M": Color(0.08, 0.09, 0.15, 0.42)
		}
		return _build_texture(key, PackedStringArray([
			"..MMMM..",
			".MDDDDM.",
			"MDDDDDDM",
			"MDDDDDDM",
			".MDDDDM.",
			"..MMMM.."
		]), s_pal, 2, false)
	var r_pal: Dictionary = {
		"S": Color(0.32, 0.38, 0.54, 0.78),
		"D": Color(0.16, 0.20, 0.32, 0.78)
	}
	return _build_texture(key, PackedStringArray([
		".SS...D.",
		"SDD..SS.",
		".....DD.",
		".DD....."
	]), r_pal, 2, false)

func get_upgrade_icon(upgrade_id: String) -> ImageTexture:
	var key: String = "upg_" + upgrade_id
	var pal: Dictionary = {
		"W": Color(1.0, 1.0, 1.0, 1.0),
		"C": Color(0.24, 0.95, 1.0, 1.0),
		"G": Color(1.0, 0.86, 0.24, 1.0),
		"R": Color(1.0, 0.28, 0.48, 1.0),
		"P": Color(0.76, 0.36, 1.0, 1.0),
		"M": Color(0.28, 1.0, 0.64, 1.0)
	}
	var rows: PackedStringArray = PackedStringArray([
		"..GGGG..",
		".GCCCCG.",
		"GCWWWWCG",
		"GCWWWWCG",
		"GCWWWWCG",
		"GCWWWWCG",
		".GCCCCG.",
		"..GGGG.."
	])
	match upgrade_id:
		"twin_orb":
			rows = PackedStringArray([
				".CCC....",
				"CWWWC...",
				".CCC.GGG",
				"....GWWG",
				"....GWWG",
				".....GGG",
				"........",
				"........"
			])
		"magnetic":
			rows = PackedStringArray([
				".RR..CC.",
				"RWR..CWC",
				"RRR..CCC",
				"RRRRCCCC",
				".RRRRCC.",
				"..RRCC..",
				"........",
				"........"
			])
		"shock_dash":
			rows = PackedStringArray([
				"....GGG.",
				"...GGG..",
				"..GGG...",
				".GGGGGG.",
				"...GGG..",
				"..GGG...",
				".GG.....",
				"........"
			])
		"vampiric":
			rows = PackedStringArray([
				".RR..RR.",
				"RWRRRRRR",
				"RRRRRRRR",
				".RRRRRR.",
				"..RRRR..",
				"...MM...",
				"..MMMM..",
				"...MM..."
			])
		"pinball_wiz":
			rows = PackedStringArray([
				"..GGGG..",
				".GWWWWG.",
				"GWGGGGWG",
				"GWGGGGWG",
				".GWWWWG.",
				"..GGGG..",
				"........",
				"........"
			])
		"wide_arc":
			rows = PackedStringArray([
				"....CCC.",
				".....CWC",
				"......CW",
				"......CW",
				"......CW",
				".....CWC",
				"....CCC.",
				"........"
			])
		"hypernova":
			rows = PackedStringArray([
				"...PP...",
				"...WW...",
				".PPWWPP.",
				"PWWWWWWP",
				".PPWWPP.",
				"...WW...",
				"...PP...",
				"........"
			])
		"aftershock":
			rows = PackedStringArray([
				".R....R.",
				"..R..R..",
				"...GG...",
				"..GWWG..",
				"..GWWG..",
				"...GG...",
				"..R..R..",
				".R....R."
			])
		"armor_hull":
			rows = PackedStringArray([
				".MMMMMM.",
				"MWWWWWWM",
				"MWMMMMWM",
				"MWMMMMWM",
				".MWWWWM.",
				"..MMMM..",
				"...MM...",
				"........"
			])
		"multi_shot":
			rows = PackedStringArray([
				"..G..G..",
				".GWG.GWG",
				".GWG.GWG",
				"..G.G.G.",
				"...GWG..",
				"...GWG..",
				"....G...",
				"........"
			])
		"mana_reactor":
			rows = PackedStringArray([
				"..CCCC..",
				".CWWWWC.",
				"CWCCCCWC",
				"CWCWWCWC",
				"CWCCCCWC",
				".CWWWWC.",
				"..CCCC..",
				"........"
			])
		"ricochet_plus":
			rows = PackedStringArray([
				"......CC",
				"....CCWC",
				"..CC..CC",
				"CCW.....",
				"..CC....",
				"....CC..",
				"......CC",
				"........"
			])
		"spell_amp":
			rows = PackedStringArray([
				"...PP...",
				"..PWWP..",
				".PWWWWP.",
				"PWWRRWWP",
				"PWWRRWWP",
				".PWWWWP.",
				"..PWWP..",
				"...PP..."
			])
		"orb_pad":
			rows = PackedStringArray([
				".CCCCCC.",
				"CWWWWWWC",
				"CWMMMMWC",
				"CWMGGMWC",
				"CWMMMMWC",
				".CWWWWC.",
				"..CCCC..",
				"........"
			])
		"gunner_gatling", "gunner_split_slug", "gunner_pierce_mag":
			rows = PackedStringArray([
				".GG..GG.",
				"GWWGGWWG",
				".GGCCGG.",
				"..CWWC..",
				"..CCCC..",
				".CC..CC.",
				"CC....CC",
				"........"
			])
		"laser_prism_split", "laser_chain_arc", "laser_nova_nodes":
			rows = PackedStringArray([
				"...MM...",
				"..MWWM..",
				".MWCCWM.",
				"MWCCCCWM",
				".GGGGGG.",
				"..C..C..",
				".C....C.",
				"........"
			])
		"hook_whiplash", "hook_barbed_net", "hook_vortex_spin":
			rows = PackedStringArray([
				"..GGGG..",
				".GW..WG.",
				"GW....WG",
				"GW.GG.WG",
				".GGGGGG.",
				"...GG...",
				"...GG...",
				"..GGGG.."
			])
		"molotov_cluster", "molotov_blue_flame", "molotov_fire_trail":
			rows = PackedStringArray([
				"...GG...",
				"..GWWG..",
				".RRRRRR.",
				"RRWWWWWR",
				"RRGGGGGR",
				"RRRRRRRR",
				".RRRRRR.",
				"........"
			])
		"gauntlet_wave_blade", "gauntlet_aegis_counter", "gauntlet_thunder_slam":
			rows = PackedStringArray([
				"..PPPP..",
				"....PPCC",
				"..GG.CWW",
				".GWWGCWW",
				".GWWGCWW",
				"..GG.CWW",
				"....PPCC",
				"..PPPP.."
			])
		"mythic_omega_barrage":
			rows = PackedStringArray([
				"G..GG..G",
				"WG.WW.GW",
				"GG.GG.GG",
				".CCCCCC.",
				"CWWWWWWC",
				".GGGGGG.",
				"..GWWG..",
				"...GG..."
			])
		"mythic_chrono_parry":
			rows = PackedStringArray([
				".GGGGGG.",
				"GCCCCCCW",
				".CW..WC.",
				"..CWWC..",
				"..CWWC..",
				".CW..WC.",
				"GCCCCCCG",
				".GGGGGG."
			])
		"mythic_orb_mastery":
			rows = PackedStringArray([
				"..GGGG..",
				".GWWWWG.",
				"GWMMMMWG",
				"GWMCCMWG",
				"GWMCCMWG",
				"GWMMMMWG",
				".GWWWWG.",
				"..GGGG.."
			])
		"mythic_soul_overdrive":
			rows = PackedStringArray([
				".RR..RR.",
				"RWWGGWWR",
				"RRRWWWRR",
				".RRPPRR.",
				"..RPPR..",
				"..GGGG..",
				"...WW...",
				"........"
			])
		"mythic_tri_star_orbs":
			rows = PackedStringArray([
				"...GG...",
				"..GWWG..",
				"...GG...",
				"CC....PP",
				"WW....WW",
				"CC.MM.PP",
				"...WW...",
				"...MM..."
			])
		"mythic_phoenix_core":
			rows = PackedStringArray([
				"R..GG..R",
				"RRGWWGRR",
				"RGGWWGGR",
				".RRRRRR.",
				"..GGGG..",
				".R.GG.R.",
				"R..WW..R",
				"...GG..."
			])
	return _build_texture(key, rows, pal, 3, true)

func get_brazier_frames() -> Array[ImageTexture]:
	return get_brazier_frames_for_biome(0)

func get_brazier_frames_for_biome(biome_idx: int) -> Array[ImageTexture]:
	var flame_hi: Color = Color(0.24, 0.96, 1.0, 1.0)
	var flame_mid: Color = Color(0.14, 0.56, 0.92, 1.0)
	match biome_idx:
		1:
			flame_hi = Color(1.0, 0.86, 0.24, 1.0)
			flame_mid = Color(1.0, 0.38, 0.12, 1.0)
		2:
			flame_hi = Color(0.72, 1.0, 1.0, 1.0)
			flame_mid = Color(0.28, 0.82, 0.98, 1.0)
		3:
			flame_hi = Color(0.96, 0.48, 1.0, 1.0)
			flame_mid = Color(0.56, 0.18, 0.88, 1.0)
		4:
			flame_hi = Color(0.56, 1.0, 0.68, 1.0)
			flame_mid = Color(0.16, 0.82, 0.48, 1.0)
		5:
			flame_hi = Color(1.0, 0.94, 0.36, 1.0)
			flame_mid = Color(1.0, 0.44, 0.22, 1.0)
		6:
			flame_hi = Color(1.0, 0.48, 0.90, 1.0)
			flame_mid = Color(0.68, 0.18, 0.92, 1.0)
		7:
			flame_hi = Color(0.72, 1.0, 0.26, 1.0)
			flame_mid = Color(0.28, 0.82, 0.14, 1.0)
		8:
			flame_hi = Color(1.0, 0.82, 0.34, 1.0)
			flame_mid = Color(1.0, 0.24, 0.52, 1.0)
		9:
			flame_hi = Color(1.0, 0.94, 0.38, 1.0)
			flame_mid = Color(1.0, 0.56, 0.12, 1.0)
		10:
			flame_hi = Color(0.90, 0.82, 1.0, 1.0)
			flame_mid = Color(0.58, 0.44, 0.98, 1.0)
		11:
			flame_hi = Color(0.46, 1.0, 0.90, 1.0)
			flame_mid = Color(0.12, 0.68, 0.78, 1.0)
		12:
			flame_hi = Color(1.0, 0.52, 0.94, 1.0)
			flame_mid = Color(0.36, 0.88, 1.0, 1.0)

	var pal: Dictionary = {
		"W": Color(1.0, 1.0, 1.0, 1.0),
		"C": flame_hi,
		"B": flame_mid,
		"G": Color(0.92, 0.72, 0.22, 1.0),
		"S": Color(0.28, 0.34, 0.48, 1.0),
		"D": Color(0.15, 0.18, 0.28, 1.0)
	}
	var b0: PackedStringArray = PackedStringArray([
		".....CC.....",
		"....CWWC....",
		"...CCWWBC...",
		"...BCWWCB...",
		"..GBCCCCBG..",
		"..GGGGGGGG..",
		"...SSSSSS...",
		"...SDDDDS...",
		"..SSDDDDSS.."
	])
	var b1: PackedStringArray = PackedStringArray([
		"....CC......",
		"...CWWCC....",
		"...BCWWCC...",
		"...CCWWBC...",
		"..GBCCCCBG..",
		"..GGGGGGGG..",
		"...SSSSSS...",
		"...SDDDDS...",
		"..SSDDDDSS.."
	])
	return [
		_build_texture("brazier_b%d_0" % biome_idx, b0, pal, 2, true),
		_build_texture("brazier_b%d_1" % biome_idx, b1, pal, 2, true)
	]

func get_arena_floor_texture(width_px: int, height_px: int) -> ImageTexture:
	return get_arena_floor_texture_for_biome(width_px, height_px, 0)

func get_arena_floor_texture_for_biome(width_px: int, height_px: int, biome_idx: int) -> ImageTexture:
	var key: String = "arena_floor_b%d_%dx%d" % [biome_idx, width_px, height_px]
	if _cache.has(key):
		return _cache[key] as ImageTexture

	var scale_p: int = 2
	var lw: int = int(width_px / scale_p)
	var lh: int = int(height_px / scale_p)
	var img: Image = Image.create(width_px, height_px, false, Image.FORMAT_RGBA8)

	var col_bg: Color = Color(0.055, 0.068, 0.125, 1.0)
	var col_hi: Color = Color(0.082, 0.102, 0.180, 1.0)
	var col_seam: Color = Color(0.036, 0.044, 0.086, 1.0)
	var col_rivet: Color = Color(0.125, 0.165, 0.275, 1.0)
	var col_rune: Color = Color(0.11, 0.34, 0.52, 1.0)
	var col_warn_a: Color = Color(0.14, 0.13, 0.10, 1.0)
	var col_warn_b: Color = Color(0.06, 0.07, 0.12, 1.0)

	match biome_idx:
		1:
			col_bg = Color(0.11, 0.055, 0.05, 1.0)
			col_hi = Color(0.16, 0.08, 0.065, 1.0)
			col_seam = Color(0.28, 0.09, 0.03, 1.0)
			col_rivet = Color(0.42, 0.20, 0.10, 1.0)
			col_rune = Color(0.58, 0.24, 0.06, 1.0)
			col_warn_a = Color(0.32, 0.16, 0.04, 1.0)
			col_warn_b = Color(0.10, 0.05, 0.04, 1.0)
		2:
			col_bg = Color(0.055, 0.115, 0.175, 1.0)
			col_hi = Color(0.095, 0.185, 0.265, 1.0)
			col_seam = Color(0.04, 0.085, 0.14, 1.0)
			col_rivet = Color(0.24, 0.46, 0.62, 1.0)
			col_rune = Color(0.20, 0.54, 0.68, 1.0)
			col_warn_a = Color(0.14, 0.28, 0.38, 1.0)
			col_warn_b = Color(0.05, 0.10, 0.16, 1.0)
		3:
			col_bg = Color(0.075, 0.042, 0.125, 1.0)
			col_hi = Color(0.115, 0.068, 0.185, 1.0)
			col_seam = Color(0.042, 0.022, 0.078, 1.0)
			col_rivet = Color(0.26, 0.14, 0.40, 1.0)
			col_rune = Color(0.42, 0.16, 0.62, 1.0)
			col_warn_a = Color(0.22, 0.08, 0.30, 1.0)
			col_warn_b = Color(0.06, 0.03, 0.10, 1.0)
		4:
			col_bg = Color(0.042, 0.105, 0.082, 1.0)
			col_hi = Color(0.075, 0.168, 0.132, 1.0)
			col_seam = Color(0.024, 0.062, 0.048, 1.0)
			col_rivet = Color(0.16, 0.44, 0.32, 1.0)
			col_rune = Color(0.18, 0.62, 0.38, 1.0)
			col_warn_a = Color(0.18, 0.32, 0.10, 1.0)
			col_warn_b = Color(0.04, 0.08, 0.06, 1.0)
		5:
			col_bg = Color(0.105, 0.072, 0.048, 1.0)
			col_hi = Color(0.165, 0.118, 0.072, 1.0)
			col_seam = Color(0.062, 0.038, 0.024, 1.0)
			col_rivet = Color(0.48, 0.36, 0.14, 1.0)
			col_rune = Color(0.62, 0.44, 0.12, 1.0)
			col_warn_a = Color(0.36, 0.24, 0.06, 1.0)
			col_warn_b = Color(0.09, 0.05, 0.03, 1.0)
		6:
			col_bg = Color(0.085, 0.036, 0.095, 1.0)
			col_hi = Color(0.145, 0.058, 0.155, 1.0)
			col_seam = Color(0.045, 0.018, 0.058, 1.0)
			col_rivet = Color(0.52, 0.18, 0.46, 1.0)
			col_rune = Color(0.72, 0.24, 0.58, 1.0)
			col_warn_a = Color(0.38, 0.12, 0.28, 1.0)
			col_warn_b = Color(0.07, 0.03, 0.09, 1.0)
		7:
			col_bg = Color(0.052, 0.095, 0.042, 1.0)
			col_hi = Color(0.086, 0.155, 0.068, 1.0)
			col_seam = Color(0.028, 0.056, 0.022, 1.0)
			col_rivet = Color(0.28, 0.52, 0.14, 1.0)
			col_rune = Color(0.42, 0.68, 0.16, 1.0)
			col_warn_a = Color(0.24, 0.36, 0.08, 1.0)
			col_warn_b = Color(0.05, 0.09, 0.03, 1.0)
		8:
			col_bg = Color(0.098, 0.042, 0.068, 1.0)
			col_hi = Color(0.156, 0.068, 0.108, 1.0)
			col_seam = Color(0.054, 0.022, 0.038, 1.0)
			col_rivet = Color(0.52, 0.22, 0.34, 1.0)
			col_rune = Color(0.68, 0.24, 0.42, 1.0)
			col_warn_a = Color(0.36, 0.14, 0.20, 1.0)
			col_warn_b = Color(0.08, 0.03, 0.05, 1.0)
		9:
			col_bg = Color(0.115, 0.064, 0.032, 1.0)
			col_hi = Color(0.178, 0.104, 0.052, 1.0)
			col_seam = Color(0.068, 0.034, 0.016, 1.0)
			col_rivet = Color(0.56, 0.34, 0.12, 1.0)
			col_rune = Color(0.72, 0.44, 0.12, 1.0)
			col_warn_a = Color(0.40, 0.22, 0.06, 1.0)
			col_warn_b = Color(0.09, 0.05, 0.02, 1.0)
		10:
			col_bg = Color(0.068, 0.058, 0.128, 1.0)
			col_hi = Color(0.112, 0.096, 0.196, 1.0)
			col_seam = Color(0.038, 0.032, 0.078, 1.0)
			col_rivet = Color(0.36, 0.30, 0.58, 1.0)
			col_rune = Color(0.48, 0.38, 0.74, 1.0)
			col_warn_a = Color(0.24, 0.20, 0.38, 1.0)
			col_warn_b = Color(0.06, 0.05, 0.11, 1.0)
		11:
			col_bg = Color(0.032, 0.088, 0.112, 1.0)
			col_hi = Color(0.056, 0.142, 0.176, 1.0)
			col_seam = Color(0.018, 0.052, 0.068, 1.0)
			col_rivet = Color(0.14, 0.44, 0.48, 1.0)
			col_rune = Color(0.16, 0.58, 0.58, 1.0)
			col_warn_a = Color(0.10, 0.28, 0.30, 1.0)
			col_warn_b = Color(0.03, 0.07, 0.09, 1.0)
		12:
			col_bg = Color(0.078, 0.038, 0.115, 1.0)
			col_hi = Color(0.132, 0.064, 0.185, 1.0)
			col_seam = Color(0.042, 0.020, 0.068, 1.0)
			col_rivet = Color(0.48, 0.22, 0.58, 1.0)
			col_rune = Color(0.68, 0.26, 0.72, 1.0)
			col_warn_a = Color(0.34, 0.12, 0.38, 1.0)
			col_warn_b = Color(0.06, 0.03, 0.10, 1.0)

	var cx: int = lw / 2
	var cy: int = lh / 2

	for y: int in range(lh):
		for x: int in range(lw):
			var tx: int = x % 16
			var ty: int = y % 16
			var tile_hash: int = ((x / 16) * 73856093) ^ ((y / 16) * 19349663)
			var c: Color = col_bg

			if tx == 0 or ty == 0:
				c = col_seam
			elif tx == 1 or ty == 1:
				c = col_hi
			elif (tx == 3 and ty == 3) or (tx == 13 and ty == 13):
				c = col_rivet
			elif biome_idx == 1 and ((tx + ty) % 8 == 0) and (tile_hash & 3) == 0:
				c = col_seam
			elif biome_idx == 2 and (tx == ty) and (tile_hash & 3) == 1:
				c = col_hi
			elif (tile_hash & 7) == 0 and tx == 8 and ty >= 4 and ty <= 11:
				c = col_seam

			var edge_dist: int = mini(mini(x, lw - 1 - x), mini(y, lh - 1 - y))
			if edge_dist < 7:
				c = col_warn_a if ((x + y) / 4) % 2 == 0 else col_warn_b

			var dx: int = x - cx
			var dy: int = y - cy
			var dist_sq: int = dx * dx + dy * dy
			if (dist_sq >= 46 * 46 and dist_sq <= 48 * 48) or (dist_sq >= 16 * 16 and dist_sq <= 17 * 17):
				c = col_rune
			elif biome_idx == 2 and (absi(dx) + absi(dy) >= 52 and absi(dx) + absi(dy) <= 54):
				c = col_rune
			elif biome_idx == 3 and (dist_sq >= 72 * 72 and dist_sq <= 74 * 74):
				c = col_rune
			elif (absi(dx) == 0 and absi(dy) < 62 and (absi(dy) % 4) < 2) or (absi(dy) == 0 and absi(dx) < 62 and (absi(dx) % 4) < 2):
				c = col_rune

			for sy: int in range(scale_p):
				for sx: int in range(scale_p):
					img.set_pixel(x * scale_p + sx, y * scale_p + sy, c)

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

func get_map_preview_tex(level_idx: int) -> ImageTexture:
	var key: String = "map_prev_%d" % level_idx
	if _cache.has(key):
		return _cache[key] as ImageTexture

	var level_dict: Dictionary = GameData.LEVELS[clampi(level_idx, 0, GameData.LEVELS.size() - 1)]
	var biome_idx: int = int(level_dict.get("index", level_idx))
	var w: int = 116
	var h: int = 60
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var bg: Color = Color(0.06, 0.08, 0.15, 1.0)
	var border: Color = Color(0.22, 0.92, 1.0, 1.0)
	var haz_col: Color = Color(0.22, 0.92, 1.0, 1.0)
	match biome_idx:
		1:
			bg = Color(0.14, 0.06, 0.05, 1.0)
			border = Color(1.0, 0.52, 0.16, 1.0)
			haz_col = Color(1.0, 0.36, 0.08, 1.0)
		2:
			bg = Color(0.06, 0.14, 0.22, 1.0)
			border = Color(0.44, 0.98, 0.92, 1.0)
			haz_col = Color(0.56, 0.96, 1.0, 1.0)
		3:
			bg = Color(0.09, 0.05, 0.16, 1.0)
			border = Color(0.86, 0.36, 1.0, 1.0)
			haz_col = Color(0.76, 0.24, 0.98, 1.0)
		4:
			bg = Color(0.05, 0.14, 0.10, 1.0)
			border = Color(0.32, 1.0, 0.56, 1.0)
			haz_col = Color(0.42, 1.0, 0.68, 1.0)
		5:
			bg = Color(0.14, 0.10, 0.05, 1.0)
			border = Color(1.0, 0.84, 0.24, 1.0)
			haz_col = Color(1.0, 0.68, 0.20, 1.0)
		7:
			bg = Color(0.06, 0.14, 0.04, 1.0)
			border = Color(0.56, 1.0, 0.22, 1.0)
			haz_col = Color(0.68, 1.0, 0.24, 1.0)
		8:
			bg = Color(0.15, 0.05, 0.09, 1.0)
			border = Color(1.0, 0.28, 0.56, 1.0)
			haz_col = Color(1.0, 0.80, 0.30, 1.0)
		9:
			bg = Color(0.16, 0.08, 0.03, 1.0)
			border = Color(1.0, 0.68, 0.18, 1.0)
			haz_col = Color(1.0, 0.48, 0.14, 1.0)
		10:
			bg = Color(0.08, 0.07, 0.17, 1.0)
			border = Color(0.76, 0.62, 1.0, 1.0)
			haz_col = Color(0.62, 0.96, 1.0, 1.0)
		11:
			bg = Color(0.04, 0.12, 0.16, 1.0)
			border = Color(0.18, 0.96, 0.78, 1.0)
			haz_col = Color(0.34, 1.0, 0.88, 1.0)
		12:
			bg = Color(0.12, 0.04, 0.16, 1.0)
			border = Color(1.0, 0.36, 0.88, 1.0)
			haz_col = Color(0.42, 0.96, 1.0, 1.0)

	img.fill(bg)
	for x: int in range(w):
		for y: int in range(h):
			if x < 2 or x >= w - 2 or y < 2 or y >= h - 2:
				img.set_pixel(x, y, border)
			elif x % 12 == 0 or y % 12 == 0:
				img.set_pixel(x, y, bg.lightened(0.10))

	var hazards: Array = level_dict.get("hazards", [])
	for hz_raw: Variant in hazards:
		var hz: Dictionary = hz_raw as Dictionary
		var hpos: Vector2 = hz.get("pos", Vector2.ZERO)
		var px: int = clampi(int((hpos.x + 580.0) / 10.0), 4, w - 5)
		var py: int = clampi(int((hpos.y + 300.0) / 10.0), 4, h - 5)
		for oy: int in range(-5, 6):
			for ox: int in range(-5, 6):
				if ox * ox + oy * oy <= 25:
					img.set_pixel(clampi(px + ox, 2, w - 3), clampi(py + oy, 2, h - 3), haz_col)

	var pillars: Array = level_dict.get("pillars", [])
	for p_raw: Variant in pillars:
		var ppos: Vector2 = p_raw as Vector2
		var px: int = clampi(int((ppos.x + 580.0) / 10.0), 4, w - 5)
		var py: int = clampi(int((ppos.y + 300.0) / 10.0), 4, h - 5)
		for oy: int in range(-3, 4):
			for ox: int in range(-3, 4):
				img.set_pixel(clampi(px + ox, 2, w - 3), clampi(py + oy, 2, h - 3), Color(0.82, 0.88, 0.98, 1.0))

	var bumpers: Array = level_dict.get("bumpers", [])
	for b_raw: Variant in bumpers:
		var bpos: Vector2 = b_raw as Vector2
		var bx: int = clampi(int((bpos.x + 580.0) / 10.0), 4, w - 5)
		var by: int = clampi(int((bpos.y + 300.0) / 10.0), 4, h - 5)
		for oy: int in range(-2, 3):
			for ox: int in range(-2, 3):
				if ox * ox + oy * oy <= 5:
					img.set_pixel(clampi(bx + ox, 2, w - 3), clampi(by + oy, 2, h - 3), Color(1.0, 0.88, 0.24, 1.0))

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex
