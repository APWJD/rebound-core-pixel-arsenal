extends Control

class BackdropCanvas extends Control:
	var anim_time: float = 0.0
	var accent_color: Color = Color(0.24, 0.92, 1.0, 1.0)

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		anim_time += delta
		queue_redraw()

	func _draw() -> void:
		var vp: Vector2 = size
		draw_rect(Rect2(Vector2.ZERO, vp), Color(0.03, 0.035, 0.075, 1.0), true)

		var step: float = 40.0
		var scroll_x: float = fmod(anim_time * 18.0, step)
		var scroll_y: float = fmod(anim_time * 12.0, step)
		var grid_col: Color = Color(accent_color.r, accent_color.g, accent_color.b, 0.08)

		var gx: float = -step + scroll_x
		while gx < vp.x + step:
			draw_line(Vector2(roundf(gx), 0.0), Vector2(roundf(gx), vp.y), grid_col, 1.0)
			gx += step

		var gy: float = -step + scroll_y
		while gy < vp.y + step:
			draw_line(Vector2(0.0, roundf(gy)), Vector2(vp.x, roundf(gy)), grid_col, 1.0)
			gy += step

		for i: int in range(28):
			var px: float = fmod(float(i * 173) + anim_time * float(14 + (i % 5) * 6), maxf(vp.x, 1280.0))
			var py: float = fmod(float(i * 97) + sin(anim_time * 1.4 + float(i)) * 18.0 + 720.0, maxf(vp.y, 720.0))
			var sz: float = 4.0 if (i % 3 == 0) else 2.0
			var twinkle: float = 0.22 + 0.20 * sin(anim_time * 4.0 + float(i))
			draw_rect(Rect2(roundf(px), roundf(py), sz, sz), Color(accent_color.r, accent_color.g, accent_color.b, twinkle), true)

		draw_rect(Rect2(6.0, 6.0, vp.x - 12.0, vp.y - 12.0), Color(accent_color.r, accent_color.g, accent_color.b, 0.32), false, 4.0)


class MenuScanlineCanvas extends Control:
	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var vp: Vector2 = size
		var col: Color = Color(0.01, 0.01, 0.03, 0.18)
		var y: float = 0.0
		while y < vp.y:
			draw_rect(Rect2(0.0, y, vp.x, 2.0), col, true)
			y += 4.0


@onready var backdrop_holder: Control = $BackdropHolder
@onready var main_margin: MarginContainer = $MainMargin
@onready var main_vbox: VBoxContainer = $MainMargin/MainVBox
@onready var title_label: Label = $MainMargin/MainVBox/HeaderBox/TitleLabel
@onready var subtitle_label: Label = $MainMargin/MainVBox/HeaderBox/SubtitleLabel
@onready var char_section_label: Label = $MainMargin/MainVBox/CharSectionLabel
@onready var char_row: HBoxContainer = $MainMargin/MainVBox/CharRow
@onready var map_section_label: Label = $MainMargin/MainVBox/MapSectionLabel
@onready var map_scroll: ScrollContainer = $MainMargin/MainVBox/MapScroll
@onready var map_row: GridContainer = $MainMargin/MainVBox/MapScroll/MapRow
@onready var loadout_summary_label: Label = $MainMargin/MainVBox/LaunchRow/LoadoutSummaryLabel
@onready var deploy_button: Button = $MainMargin/MainVBox/LaunchRow/DeployButton
@onready var infinite_button: Button = $MainMargin/MainVBox/LaunchRow/InfiniteButton
@onready var footer_hint_label: Label = $MainMargin/MainVBox/FooterHintLabel
@onready var scanline_holder: Control = $ScanlineHolder

var _selected_char_idx: int = 0
var _selected_level_idx: int = 0
var _crt_enabled: bool = true
var _anim_clock: float = 0.0

var _backdrop: BackdropCanvas = null
var _char_panels: Array[PanelContainer] = []
var _char_portraits: Array[TextureRect] = []
var _char_buttons: Array[Button] = []
var _map_panels: Array[PanelContainer] = []
var _map_buttons: Array[Button] = []

func _ready() -> void:
	get_tree().paused = false
	GameFeel.boss_music_mode = false
	GameFeel.infinite_wave_tempo_boost = 0.0
	_selected_char_idx = clampi(GameData.selected_character_idx, 0, GameData.CHARACTERS.size() - 1)
	_selected_level_idx = clampi(GameData.selected_level_idx, 0, GameData.LEVELS.size() - 1)
	GameFeel.current_biome = int(GameData.LEVELS[_selected_level_idx].get("index", _selected_level_idx))

	_backdrop = BackdropCanvas.new()
	backdrop_holder.add_child(_backdrop)

	var scan_c: MenuScanlineCanvas = MenuScanlineCanvas.new()
	scanline_holder.add_child(scan_c)

	_style_static_labels()
	_build_character_cards()
	_build_map_cards()

	if not deploy_button.pressed.is_connected(_on_deploy_pressed):
		deploy_button.pressed.connect(_on_deploy_pressed)
	if not infinite_button.pressed.is_connected(_on_infinite_pressed):
		infinite_button.pressed.connect(_on_infinite_pressed)
	if not infinite_button.mouse_entered.is_connected(_on_infinite_hovered):
		infinite_button.mouse_entered.connect(_on_infinite_hovered)

	_refresh_selection_visuals()

func _on_infinite_hovered() -> void:
	GameFeel.current_biome = 6

func _style_static_labels() -> void:
	main_margin.add_theme_constant_override("margin_left", 22)
	main_margin.add_theme_constant_override("margin_right", 22)
	main_margin.add_theme_constant_override("margin_top", 10)
	main_margin.add_theme_constant_override("margin_bottom", 8)
	main_vbox.add_theme_constant_override("separation", 6)

	_style_label(title_label, 25, Color(0.28, 0.96, 1.0, 1.0), 5)
	_style_label(subtitle_label, 12, Color(0.78, 0.90, 1.0, 0.95), 3)
	_style_label(char_section_label, 13, Color(1.0, 0.88, 0.28, 1.0), 4)
	_style_label(map_section_label, 13, Color(0.42, 0.98, 0.86, 1.0), 4)
	_style_label(loadout_summary_label, 13, Color(0.95, 0.98, 1.0, 1.0), 4)
	_style_label(footer_hint_label, 11, Color(0.66, 0.80, 0.96, 0.92), 3)

	char_row.add_theme_constant_override("separation", 12)
	map_row.columns = 3
	map_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	map_row.add_theme_constant_override("h_separation", 12)
	map_row.add_theme_constant_override("v_separation", 8)

	deploy_button.custom_minimum_size = Vector2(256.0, 40.0)
	deploy_button.add_theme_font_size_override("font_size", 14)
	infinite_button.custom_minimum_size = Vector2(284.0, 40.0)
	infinite_button.add_theme_font_size_override("font_size", 14)

func _style_label(lbl: Label, fsize: int, col: Color, outline_px: int) -> void:
	lbl.add_theme_font_size_override("font_size", fsize)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.06, 0.98))
	lbl.add_theme_constant_override("outline_size", outline_px)

func _build_character_cards() -> void:
	_char_panels.clear()
	_char_portraits.clear()
	_char_buttons.clear()
	for old: Node in char_row.get_children():
		old.queue_free()

	for idx: int in range(GameData.CHARACTERS.size()):
		var cdict: Dictionary = GameData.CHARACTERS[idx]
		var cid: String = str(cdict.get("id", "gunner"))
		var cname: String = str(cdict.get("name", "OPERATIVE"))
		var wname: String = str(cdict.get("weapon_name", "WEAPON"))
		var tagline: String = str(cdict.get("tagline", ""))
		var stats_txt: String = str(cdict.get("stats_text", ""))
		var accent: Color = cdict.get("accent", Color(0.28, 0.94, 1.0, 1.0))

		var panel: PanelContainer = PanelContainer.new()
		panel.custom_minimum_size = Vector2(234.0, 212.0)

		var vbox: VBoxContainer = VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 3)
		panel.add_child(vbox)

		var top_lbl: Label = Label.new()
		top_lbl.text = "[%d] %s" % [idx + 1, wname]
		top_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_style_label(top_lbl, 11, accent, 3)
		vbox.add_child(top_lbl)

		var preview_hbox: HBoxContainer = HBoxContainer.new()
		preview_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
		preview_hbox.add_theme_constant_override("separation", 12)
		vbox.add_child(preview_hbox)

		var portrait: TextureRect = TextureRect.new()
		var frames: Array[ImageTexture] = PixelArt.get_character_frames(cid)
		if frames.size() > 0:
			portrait.texture = frames[0]
		portrait.custom_minimum_size = Vector2(46.0, 48.0)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		preview_hbox.add_child(portrait)

		var wicon: TextureRect = TextureRect.new()
		wicon.texture = PixelArt.get_weapon_icon_tex(cid)
		wicon.custom_minimum_size = Vector2(42.0, 34.0)
		wicon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		wicon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		preview_hbox.add_child(wicon)

		var name_lbl: Label = Label.new()
		name_lbl.text = cname
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_style_label(name_lbl, 14, Color(1.0, 0.98, 0.92, 1.0), 4)
		vbox.add_child(name_lbl)

		var st_lbl: Label = Label.new()
		st_lbl.text = stats_txt
		st_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		st_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_style_label(st_lbl, 10, Color(1.0, 0.88, 0.34, 0.96), 3)
		vbox.add_child(st_lbl)

		var desc_lbl: Label = Label.new()
		desc_lbl.text = tagline
		desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_style_label(desc_lbl, 10, Color(0.84, 0.92, 1.0, 0.94), 3)
		vbox.add_child(desc_lbl)

		var sel_btn: Button = Button.new()
		sel_btn.custom_minimum_size = Vector2(176.0, 26.0)
		sel_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		sel_btn.add_theme_font_size_override("font_size", 11)
		var captured_idx: int = idx
		sel_btn.pressed.connect(
			func() -> void:
				_select_character(captured_idx)
		)
		vbox.add_child(sel_btn)

		char_row.add_child(panel)
		_char_panels.append(panel)
		_char_portraits.append(portrait)
		_char_buttons.append(sel_btn)

func _build_map_cards() -> void:
	_map_panels.clear()
	_map_buttons.clear()
	for old: Node in map_row.get_children():
		old.queue_free()

	for idx: int in range(GameData.LEVELS.size()):
		var ldict: Dictionary = GameData.LEVELS[idx]
		var ltitle: String = str(ldict.get("title", "SECTOR"))
		var lsub: String = str(ldict.get("subtitle", ""))
		var enemies_txt: String = str(ldict.get("enemies_desc", ""))
		var accent: Color = ldict.get("accent", Color(0.22, 0.92, 1.0, 1.0))

		var panel: PanelContainer = PanelContainer.new()
		panel.custom_minimum_size = Vector2(396.0, 114.0)

		var hbox: HBoxContainer = HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 10)
		panel.add_child(hbox)

		var left_col: VBoxContainer = VBoxContainer.new()
		left_col.alignment = BoxContainer.ALIGNMENT_CENTER
		left_col.add_theme_constant_override("separation", 5)
		hbox.add_child(left_col)

		var map_tex: TextureRect = TextureRect.new()
		map_tex.texture = PixelArt.get_map_preview_tex(idx)
		map_tex.custom_minimum_size = Vector2(108.0, 56.0)
		map_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		map_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		left_col.add_child(map_tex)

		var m_btn: Button = Button.new()
		m_btn.custom_minimum_size = Vector2(108.0, 26.0)
		m_btn.add_theme_font_size_override("font_size", 11)
		var captured_m: int = idx
		m_btn.pressed.connect(
			func() -> void:
				_select_level(captured_m)
		)
		left_col.add_child(m_btn)

		var info_vbox: VBoxContainer = VBoxContainer.new()
		info_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		info_vbox.add_theme_constant_override("separation", 3)
		hbox.add_child(info_vbox)

		var t_lbl: Label = Label.new()
		t_lbl.text = ltitle
		_style_label(t_lbl, 12, accent, 4)
		info_vbox.add_child(t_lbl)

		var sub_lbl: Label = Label.new()
		sub_lbl.text = lsub
		sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_style_label(sub_lbl, 10, Color(0.96, 0.98, 1.0, 0.95), 3)
		info_vbox.add_child(sub_lbl)

		var foe_lbl: Label = Label.new()
		foe_lbl.text = "Hostiles: " + enemies_txt
		foe_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_style_label(foe_lbl, 10, Color(0.74, 0.88, 1.0, 0.92), 3)
		info_vbox.add_child(foe_lbl)

		map_row.add_child(panel)
		_map_panels.append(panel)
		_map_buttons.append(m_btn)

func _select_character(idx: int) -> void:
	var clamped: int = clampi(idx, 0, GameData.CHARACTERS.size() - 1)
	if clamped != _selected_char_idx:
		_selected_char_idx = clamped
		GameFeel.play_menu_move()
	_refresh_selection_visuals()

func _select_level(idx: int) -> void:
	var clamped: int = clampi(idx, 0, GameData.LEVELS.size() - 1)
	_selected_level_idx = clamped
	GameFeel.current_biome = int(GameData.LEVELS[_selected_level_idx].get("index", _selected_level_idx))
	GameFeel.play_menu_move()
	_refresh_selection_visuals()
	if _selected_level_idx >= 0 and _selected_level_idx < _map_panels.size() and is_instance_valid(map_scroll):
		map_scroll.ensure_control_visible(_map_panels[_selected_level_idx])

func _refresh_selection_visuals() -> void:
	for i: int in range(_char_panels.size()):
		var cdict: Dictionary = GameData.CHARACTERS[i]
		var accent: Color = cdict.get("accent", Color(0.28, 0.94, 1.0, 1.0))
		var selected: bool = i == _selected_char_idx
		var st: StyleBoxFlat = StyleBoxFlat.new()
		st.bg_color = Color(0.10, 0.14, 0.25, 0.98) if selected else Color(0.05, 0.07, 0.13, 0.94)
		st.border_color = accent if selected else Color(accent.r * 0.45, accent.g * 0.45, accent.b * 0.45, 0.72)
		var bw: int = 4 if selected else 2
		st.border_width_left = bw
		st.border_width_right = bw
		st.border_width_top = bw
		st.border_width_bottom = bw
		st.content_margin_left = 8.0
		st.content_margin_right = 8.0
		st.content_margin_top = 6.0
		st.content_margin_bottom = 6.0
		_char_panels[i].add_theme_stylebox_override("panel", st)
		_char_buttons[i].text = "★ EQUIPPED ★" if selected else "SELECT [%d]" % (i + 1)

	for j: int in range(_map_panels.size()):
		var ldict: Dictionary = GameData.LEVELS[j]
		var m_acc: Color = ldict.get("accent", Color(0.22, 0.92, 1.0, 1.0))
		var m_sel: bool = j == _selected_level_idx
		var mst: StyleBoxFlat = StyleBoxFlat.new()
		mst.bg_color = Color(0.10, 0.13, 0.24, 0.98) if m_sel else Color(0.05, 0.06, 0.12, 0.94)
		mst.border_color = m_acc if m_sel else Color(m_acc.r * 0.45, m_acc.g * 0.45, m_acc.b * 0.45, 0.70)
		var mbw: int = 4 if m_sel else 2
		mst.border_width_left = mbw
		mst.border_width_right = mbw
		mst.border_width_top = mbw
		mst.border_width_bottom = mbw
		mst.content_margin_left = 8.0
		mst.content_margin_right = 8.0
		mst.content_margin_top = 6.0
		mst.content_margin_bottom = 6.0
		_map_panels[j].add_theme_stylebox_override("panel", mst)
		_map_buttons[j].text = "★ TARGET ★" if m_sel else "SECTOR %02d" % (j + 1)

	var chosen_c: Dictionary = GameData.CHARACTERS[_selected_char_idx]
	var chosen_m: Dictionary = GameData.LEVELS[_selected_level_idx]
	var c_accent: Color = chosen_c.get("accent", Color(0.28, 0.94, 1.0, 1.0))
	var m_accent: Color = chosen_m.get("accent", Color(0.28, 0.94, 1.0, 1.0))
	if _backdrop != null:
		_backdrop.accent_color = m_accent

	loadout_summary_label.text = "READY: %s [%s]   ►   %s" % [
		str(chosen_c.get("name", "")),
		str(chosen_c.get("weapon_name", "")),
		str(chosen_m.get("title", ""))
	]
	loadout_summary_label.add_theme_color_override("font_color", c_accent)

	var btn_style: StyleBoxFlat = StyleBoxFlat.new()
	btn_style.bg_color = Color(0.10, 0.30, 0.38, 0.98)
	btn_style.border_color = Color(0.32, 1.0, 0.84, 1.0)
	btn_style.border_width_left = 3
	btn_style.border_width_right = 3
	btn_style.border_width_top = 3
	btn_style.border_width_bottom = 3
	deploy_button.add_theme_stylebox_override("normal", btn_style)

	var inf_style: StyleBoxFlat = StyleBoxFlat.new()
	inf_style.bg_color = Color(0.24, 0.08, 0.30, 0.98)
	inf_style.border_color = Color(1.0, 0.86, 0.28, 1.0)
	inf_style.border_width_left = 3
	inf_style.border_width_right = 3
	inf_style.border_width_top = 3
	inf_style.border_width_bottom = 3
	infinite_button.add_theme_stylebox_override("normal", inf_style)
	infinite_button.add_theme_color_override("font_color", Color(1.0, 0.90, 0.36, 1.0))

	if GameData.infinite_best_wave > 0:
		infinite_button.text = "∞ INFINITE MODE [I] (BEST W%d)" % GameData.infinite_best_wave
	else:
		infinite_button.text = "∞ INFINITE MODE [KEY I]"

	var m_txt: String = "ON" if GameFeel.music_enabled else "OFF"
	var crt_txt: String = "ON" if _crt_enabled else "OFF"
	subtitle_label.text = "[R] MANUAL CORE SUPPLEMENT  •  10x RAID BOSSES (+75%% BARRAGE)  •  PELLET BALL SMASHES ALL  •  [M] MUSIC: %s  •  [F1] CRT: %s" % [m_txt, crt_txt]
	scanline_holder.visible = _crt_enabled

func _process(delta: float) -> void:
	_anim_clock += delta
	for idx: int in range(_char_portraits.size()):
		var cid: String = str(GameData.CHARACTERS[idx].get("id", "gunner"))
		var frames: Array[ImageTexture] = PixelArt.get_character_frames(cid)
		if frames.size() >= 4:
			if idx == _selected_char_idx:
				_char_portraits[idx].texture = frames[2 + (int(_anim_clock * 7.5) % 2)]
			else:
				_char_portraits[idx].texture = frames[int(_anim_clock * 3.5) % 2]

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_music"):
		get_viewport().set_input_as_handled()
		GameFeel.music_enabled = not GameFeel.music_enabled
		_refresh_selection_visuals()
		return

	if event.is_action_pressed("toggle_crt"):
		get_viewport().set_input_as_handled()
		_crt_enabled = not _crt_enabled
		_refresh_selection_visuals()
		return

	var key_ev: InputEventKey = event as InputEventKey
	if key_ev == null or not key_ev.pressed or key_ev.echo:
		return

	var lvl_count: int = GameData.LEVELS.size()
	if key_ev.physical_keycode == KEY_1 or key_ev.keycode == KEY_1:
		_select_character(0)
	elif key_ev.physical_keycode == KEY_2 or key_ev.keycode == KEY_2:
		_select_character(1)
	elif key_ev.physical_keycode == KEY_3 or key_ev.keycode == KEY_3:
		_select_character(2)
	elif key_ev.physical_keycode == KEY_4 or key_ev.keycode == KEY_4:
		_select_character(3)
	elif key_ev.physical_keycode == KEY_5 or key_ev.keycode == KEY_5:
		_select_character(4)
	elif key_ev.physical_keycode == KEY_A or key_ev.keycode == KEY_LEFT:
		_select_character((_selected_char_idx + GameData.CHARACTERS.size() - 1) % GameData.CHARACTERS.size())
	elif key_ev.physical_keycode == KEY_D or key_ev.keycode == KEY_RIGHT:
		_select_character((_selected_char_idx + 1) % GameData.CHARACTERS.size())
	elif key_ev.physical_keycode == KEY_Q:
		_select_level((_selected_level_idx + lvl_count - 1) % lvl_count)
	elif key_ev.physical_keycode == KEY_E:
		_select_level((_selected_level_idx + 1) % lvl_count)
	elif key_ev.keycode == KEY_UP or key_ev.physical_keycode == KEY_W:
		_select_level((_selected_level_idx + lvl_count - 3) % lvl_count)
	elif key_ev.keycode == KEY_DOWN or key_ev.physical_keycode == KEY_S:
		_select_level((_selected_level_idx + 3) % lvl_count)
	elif key_ev.physical_keycode == KEY_I or key_ev.keycode == KEY_I:
		get_viewport().set_input_as_handled()
		_on_infinite_pressed()
	elif key_ev.keycode == KEY_ENTER or key_ev.keycode == KEY_KP_ENTER or key_ev.physical_keycode == KEY_SPACE:
		get_viewport().set_input_as_handled()
		_on_deploy_pressed()

func _on_deploy_pressed() -> void:
	GameData.start_fresh_campaign(_selected_char_idx, _selected_level_idx)
	GameFeel.play_menu_confirm()
	get_tree().change_scene_to_file("res://scenes/main.tscn")

func _on_infinite_pressed() -> void:
	GameData.start_infinite_run(_selected_char_idx)
	GameFeel.play_rare_upgrade()
	get_tree().change_scene_to_file("res://scenes/main.tscn")
