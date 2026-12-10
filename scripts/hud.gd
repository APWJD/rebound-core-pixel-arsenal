extends CanvasLayer

signal retry_requested()
signal next_level_requested()
signal menu_requested()
signal upgrade_selected(upgrade_id: String)

const BAR_WIDTH: float = 280.0
const BAR_HEIGHT: float = 16.0
const MP_HEIGHT: float = 12.0
const CHARGE_HEIGHT: float = 9.0
const COMBO_BAR_WIDTH: float = 180.0
const BOSS_BAR_WIDTH: float = 520.0
const BOSS_BAR_HEIGHT: float = 16.0

class ScanlineCanvas extends Control:
	static var _scanline_tex: ImageTexture = null

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		if _scanline_tex == null:
			var img: Image = Image.create(4, 4, false, Image.FORMAT_RGBA8)
			var line_col: Color = Color(0.01, 0.01, 0.03, 0.20)
			var clear_col: Color = Color(0.0, 0.0, 0.0, 0.0)
			for x: int in range(4):
				img.set_pixel(x, 0, line_col)
				img.set_pixel(x, 1, line_col)
				img.set_pixel(x, 2, clear_col)
				img.set_pixel(x, 3, clear_col)
			_scanline_tex = ImageTexture.create_from_image(img)

	func _draw() -> void:
		var vp_size: Vector2 = size
		if _scanline_tex != null:
			draw_texture_rect(_scanline_tex, Rect2(Vector2.ZERO, vp_size), true)
		draw_rect(Rect2(0.0, 0.0, vp_size.x, vp_size.y), Color(0.02, 0.05, 0.10, 0.28), false, 8.0)

@onready var root_control: Control = $RootControl
@onready var top_bar: MarginContainer = $RootControl/TopBar
@onready var top_row: HBoxContainer = $RootControl/TopBar/TopRow

@onready var health_panel: VBoxContainer = $RootControl/TopBar/TopRow/HealthPanel
@onready var loadout_label: Label = $RootControl/TopBar/TopRow/HealthPanel/LoadoutLabel
@onready var health_title: Label = $RootControl/TopBar/TopRow/HealthPanel/HealthTitle
@onready var bar_background: ColorRect = $RootControl/TopBar/TopRow/HealthPanel/BarBackground
@onready var rally_bar: ColorRect = $RootControl/TopBar/TopRow/HealthPanel/BarBackground/RallyBar
@onready var health_bar: ColorRect = $RootControl/TopBar/TopRow/HealthPanel/BarBackground/HealthBar
@onready var status_label: Label = $RootControl/TopBar/TopRow/HealthPanel/StatusLabel
@onready var mp_bar_bg: ColorRect = $RootControl/TopBar/TopRow/HealthPanel/MpBarBg
@onready var mp_bar: ColorRect = $RootControl/TopBar/TopRow/HealthPanel/MpBarBg/MpBar
@onready var mp_label: Label = $RootControl/TopBar/TopRow/HealthPanel/MpLabel
@onready var charge_bar_bg: ColorRect = $RootControl/TopBar/TopRow/HealthPanel/ChargeBarBg
@onready var overcharge_bar: ColorRect = $RootControl/TopBar/TopRow/HealthPanel/ChargeBarBg/OverchargeBar
@onready var charge_label: Label = $RootControl/TopBar/TopRow/HealthPanel/ChargeLabel

@onready var center_wave_panel: VBoxContainer = $RootControl/TopBar/TopRow/CenterWavePanel
@onready var sector_label: Label = $RootControl/TopBar/TopRow/CenterWavePanel/SectorLabel
@onready var wave_label: Label = $RootControl/TopBar/TopRow/CenterWavePanel/WaveLabel
@onready var enemies_label: Label = $RootControl/TopBar/TopRow/CenterWavePanel/EnemiesLabel
@onready var status_hint_label: Label = $RootControl/TopBar/TopRow/CenterWavePanel/StatusHintLabel

@onready var score_panel: VBoxContainer = $RootControl/TopBar/TopRow/ScorePanel
@onready var score_label: Label = $RootControl/TopBar/TopRow/ScorePanel/ScoreLabel
@onready var tier_label: Label = $RootControl/TopBar/TopRow/ScorePanel/TierLabel
@onready var combo_label: Label = $RootControl/TopBar/TopRow/ScorePanel/ComboLabel
@onready var combo_bar_bg: ColorRect = $RootControl/TopBar/TopRow/ScorePanel/ComboBarBg
@onready var combo_bar: ColorRect = $RootControl/TopBar/TopRow/ScorePanel/ComboBarBg/ComboBar

@onready var boss_bar_panel: VBoxContainer = $RootControl/BossBarPanel
@onready var boss_title_label: Label = $RootControl/BossBarPanel/BossTitleLabel
@onready var boss_bar_bg: ColorRect = $RootControl/BossBarPanel/BossBarBg
@onready var boss_bar_fill: ColorRect = $RootControl/BossBarPanel/BossBarBg/BossBarFill

@onready var hint_label: Label = $RootControl/HintLabel
@onready var banner_label: Label = $RootControl/BannerLabel

@onready var upgrade_overlay: ColorRect = $RootControl/UpgradeOverlay
@onready var upgrade_center: VBoxContainer = $RootControl/UpgradeOverlay/UpgradeCenter
@onready var upgrade_title: Label = $RootControl/UpgradeOverlay/UpgradeCenter/UpgradeTitle
@onready var upgrade_subtitle: Label = $RootControl/UpgradeOverlay/UpgradeCenter/UpgradeSubtitle
@onready var card_row: HBoxContainer = $RootControl/UpgradeOverlay/UpgradeCenter/CardRow

@onready var overlay_panel: ColorRect = $RootControl/OverlayPanel
@onready var modal_box: VBoxContainer = $RootControl/OverlayPanel/ModalBox
@onready var title_label: Label = $RootControl/OverlayPanel/ModalBox/TitleLabel
@onready var subtitle_label: Label = $RootControl/OverlayPanel/ModalBox/SubtitleLabel
@onready var stats_label: Label = $RootControl/OverlayPanel/ModalBox/StatsLabel
@onready var button_row: HBoxContainer = $RootControl/OverlayPanel/ModalBox/ButtonRow
@onready var action_button: Button = $RootControl/OverlayPanel/ModalBox/ButtonRow/ActionButton
@onready var menu_button: Button = $RootControl/OverlayPanel/ModalBox/ButtonRow/MenuButton

@onready var scanline_overlay: Control = $RootControl/ScanlineOverlay

var _banner_tween: Tween = null
var _tier_tween: Tween = null
var _is_pause_modal: bool = false
var _is_next_level_modal: bool = false
var _upgrade_modal_active: bool = false
var _current_choices: Array[Dictionary] = []
var _pulse_clock: float = 0.0
var _nova_ready: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_configure_layout_and_theme()
	if not action_button.pressed.is_connected(_on_action_button_pressed):
		action_button.pressed.connect(_on_action_button_pressed)
	if not menu_button.pressed.is_connected(_on_menu_button_pressed):
		menu_button.pressed.connect(_on_menu_button_pressed)

	var scan_canvas: ScanlineCanvas = ScanlineCanvas.new()
	scanline_overlay.add_child(scan_canvas)

	bar_background.custom_minimum_size = Vector2(BAR_WIDTH, BAR_HEIGHT)
	bar_background.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	bar_background.color = Color(0.06, 0.08, 0.14, 0.96)
	rally_bar.position = Vector2.ZERO
	rally_bar.size = Vector2(0.0, BAR_HEIGHT)
	rally_bar.color = Color(1.0, 0.64, 0.14, 0.96)
	health_bar.position = Vector2.ZERO
	health_bar.size = Vector2(BAR_WIDTH, BAR_HEIGHT)
	health_bar.color = Color(0.16, 0.92, 0.88, 1.0)

	mp_bar_bg.custom_minimum_size = Vector2(BAR_WIDTH, MP_HEIGHT)
	mp_bar_bg.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	mp_bar_bg.color = Color(0.05, 0.07, 0.16, 0.96)
	mp_bar.position = Vector2.ZERO
	mp_bar.size = Vector2(BAR_WIDTH, MP_HEIGHT)
	mp_bar.color = Color(0.24, 0.58, 1.0, 1.0)

	charge_bar_bg.custom_minimum_size = Vector2(BAR_WIDTH, CHARGE_HEIGHT)
	charge_bar_bg.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	charge_bar_bg.color = Color(0.06, 0.07, 0.13, 0.96)
	overcharge_bar.position = Vector2.ZERO
	overcharge_bar.size = Vector2(BAR_WIDTH * 0.25, CHARGE_HEIGHT)
	overcharge_bar.color = Color(0.28, 0.86, 1.0, 1.0)

	combo_bar_bg.custom_minimum_size = Vector2(COMBO_BAR_WIDTH, 6.0)
	combo_bar_bg.size_flags_horizontal = Control.SIZE_SHRINK_END
	combo_bar_bg.color = Color(0.08, 0.10, 0.18, 0.92)
	combo_bar.position = Vector2.ZERO
	combo_bar.size = Vector2(0.0, 6.0)
	combo_bar.color = Color(1.0, 0.84, 0.24, 1.0)

	boss_bar_bg.custom_minimum_size = Vector2(BOSS_BAR_WIDTH, BOSS_BAR_HEIGHT)
	boss_bar_bg.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	boss_bar_bg.color = Color(0.10, 0.05, 0.14, 0.96)
	boss_bar_fill.position = Vector2.ZERO
	boss_bar_fill.size = Vector2(BOSS_BAR_WIDTH, BOSS_BAR_HEIGHT)
	boss_bar_fill.color = Color(0.96, 0.22, 0.44, 1.0)
	boss_bar_panel.visible = false

	hint_label.text = "[WASD] Move  |  [LMB/J] Fire & Parry  |  [Space/RMB] Dash  |  [R] Heal Skill (MP)  |  [Shift/E] Recall  |  [Q/F] Nova  |  Pellet Ball Hits All!"
	banner_label.modulate.a = 0.0
	upgrade_overlay.visible = false
	overlay_panel.visible = false
	update_toggles(true, true)
	update_combo(1.0, 0.0)

func _process(delta: float) -> void:
	_pulse_clock += delta
	if _nova_ready:
		var pulse: float = 0.5 + 0.5 * sin(_pulse_clock * 10.0)
		overcharge_bar.color = Color(1.0, lerpf(0.76, 0.98, pulse), lerpf(0.20, 0.58, pulse), 1.0)

func _unhandled_input(event: InputEvent) -> void:
	if not _upgrade_modal_active:
		return
	var key_ev: InputEventKey = event as InputEventKey
	if key_ev == null or not key_ev.pressed or key_ev.echo:
		return
	var pick_idx: int = -1
	if key_ev.physical_keycode == KEY_1 or key_ev.keycode == KEY_1 or key_ev.keycode == KEY_KP_1:
		pick_idx = 0
	elif key_ev.physical_keycode == KEY_2 or key_ev.keycode == KEY_2 or key_ev.keycode == KEY_KP_2:
		pick_idx = 1
	elif key_ev.physical_keycode == KEY_3 or key_ev.keycode == KEY_3 or key_ev.keycode == KEY_KP_3:
		pick_idx = 2

	if pick_idx >= 0 and pick_idx < _current_choices.size():
		get_viewport().set_input_as_handled()
		var chosen_id: String = str(_current_choices[pick_idx].get("id", ""))
		_select_upgrade(chosen_id)

func _configure_layout_and_theme() -> void:
	root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_control.mouse_filter = Control.MOUSE_FILTER_PASS
	scanline_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scanline_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE

	top_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_bottom = 148.0
	top_bar.add_theme_constant_override("margin_left", 24)
	top_bar.add_theme_constant_override("margin_right", 24)
	top_bar.add_theme_constant_override("margin_top", 6)
	top_bar.add_theme_constant_override("margin_bottom", 4)
	top_row.add_theme_constant_override("separation", 18)

	health_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	health_panel.add_theme_constant_override("separation", 2)
	center_wave_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_wave_panel.add_theme_constant_override("separation", 2)
	score_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	score_panel.add_theme_constant_override("separation", 3)

	_style_pixel_label(loadout_label, 12, Color(1.0, 0.88, 0.30, 1.0), 3)
	_style_pixel_label(health_title, 10, Color(0.75, 0.90, 1.0, 1.0), 3)
	_style_pixel_label(status_label, 11, Color(0.88, 0.95, 1.0, 0.95), 3)
	_style_pixel_label(mp_label, 11, Color(0.54, 0.82, 1.0, 0.98), 3)
	_style_pixel_label(charge_label, 10, Color(0.45, 0.92, 1.0, 0.95), 3)

	sector_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_pixel_label(sector_label, 13, Color(0.38, 0.96, 1.0, 1.0), 4)

	wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_pixel_label(wave_label, 20, Color(0.95, 0.98, 1.0, 1.0), 5)

	enemies_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_pixel_label(enemies_label, 12, Color(0.68, 0.86, 0.98, 0.95), 3)

	status_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_pixel_label(status_hint_label, 11, Color(0.56, 0.74, 0.90, 0.88), 3)

	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_style_pixel_label(score_label, 21, Color(1.0, 0.96, 0.82, 1.0), 5)

	tier_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_style_pixel_label(tier_label, 14, Color(0.24, 0.92, 1.0, 1.0), 4)

	combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_style_pixel_label(combo_label, 13, Color(1.0, 0.84, 0.28, 0.95), 3)

	boss_bar_panel.anchor_left = 0.5
	boss_bar_panel.anchor_right = 0.5
	boss_bar_panel.anchor_top = 1.0
	boss_bar_panel.anchor_bottom = 1.0
	boss_bar_panel.offset_left = -270.0
	boss_bar_panel.offset_right = 270.0
	boss_bar_panel.offset_top = -78.0
	boss_bar_panel.offset_bottom = -36.0
	boss_bar_panel.add_theme_constant_override("separation", 4)
	boss_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_pixel_label(boss_title_label, 14, Color(1.0, 0.42, 0.58, 1.0), 4)

	hint_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hint_label.offset_top = -28.0
	hint_label.offset_bottom = -6.0
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_pixel_label(hint_label, 11, Color(0.66, 0.79, 0.94, 0.88), 3)

	banner_label.anchor_left = 0.5
	banner_label.anchor_right = 0.5
	banner_label.anchor_top = 0.0
	banner_label.anchor_bottom = 0.0
	banner_label.offset_left = -460.0
	banner_label.offset_right = 460.0
	banner_label.offset_top = 136.0
	banner_label.offset_bottom = 184.0
	banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style_pixel_label(banner_label, 24, Color(0.28, 0.96, 1.0, 1.0), 6)

	upgrade_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	upgrade_overlay.color = Color(0.02, 0.02, 0.06, 0.88)
	upgrade_center.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	upgrade_center.offset_left = -480.0
	upgrade_center.offset_right = 480.0
	upgrade_center.offset_top = -238.0
	upgrade_center.offset_bottom = 238.0
	upgrade_center.alignment = BoxContainer.ALIGNMENT_CENTER
	upgrade_center.add_theme_constant_override("separation", 12)

	upgrade_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_pixel_label(upgrade_title, 26, Color(1.0, 0.88, 0.28, 1.0), 6)
	upgrade_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_pixel_label(upgrade_subtitle, 14, Color(0.76, 0.90, 1.0, 0.95), 4)
	card_row.alignment = BoxContainer.ALIGNMENT_CENTER
	card_row.add_theme_constant_override("separation", 20)

	overlay_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay_panel.color = Color(0.02, 0.03, 0.07, 0.86)
	modal_box.anchor_left = 0.5
	modal_box.anchor_right = 0.5
	modal_box.anchor_top = 0.5
	modal_box.anchor_bottom = 0.5
	modal_box.offset_left = -350.0
	modal_box.offset_right = 350.0
	modal_box.offset_top = -180.0
	modal_box.offset_bottom = 180.0
	modal_box.alignment = BoxContainer.ALIGNMENT_CENTER
	modal_box.add_theme_constant_override("separation", 14)

	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_pixel_label(title_label, 28, Color(0.28, 1.0, 0.78, 1.0), 6)
	subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_pixel_label(subtitle_label, 15, Color(0.80, 0.90, 1.0, 0.95), 4)
	stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_pixel_label(stats_label, 16, Color(0.95, 0.97, 1.0, 1.0), 4)

	button_row.alignment = BoxContainer.ALIGNMENT_CENTER
	button_row.add_theme_constant_override("separation", 18)

	action_button.custom_minimum_size = Vector2(260.0, 46.0)
	action_button.add_theme_font_size_override("font_size", 15)
	menu_button.custom_minimum_size = Vector2(250.0, 46.0)
	menu_button.add_theme_font_size_override("font_size", 15)
	menu_button.text = "START PAGE / LOADOUT"

func _style_pixel_label(lbl: Label, fsize: int, col: Color, outline_px: int) -> void:
	lbl.add_theme_font_size_override("font_size", fsize)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.07, 0.98))
	lbl.add_theme_constant_override("outline_size", outline_px)

func update_loadout_header(char_name: String, weapon_name: String, accent: Color, sector_title: String, sector_accent: Color) -> void:
	loadout_label.text = "%s // %s" % [char_name, weapon_name]
	loadout_label.add_theme_color_override("font_color", accent)
	sector_label.text = sector_title
	sector_label.add_theme_color_override("font_color", sector_accent)

func update_health(current_hp: float, rally_hp: float, max_hp: float) -> void:
	var safe_max: float = maxf(max_hp, 1.0)
	var hp_ratio: float = clampf(current_hp / safe_max, 0.0, 1.0)
	var total_rally_ratio: float = clampf((current_hp + rally_hp) / safe_max, 0.0, 1.0)

	health_bar.size = Vector2(roundf(BAR_WIDTH * hp_ratio), BAR_HEIGHT)
	rally_bar.size = Vector2(roundf(BAR_WIDTH * total_rally_ratio), BAR_HEIGHT)

	if hp_ratio <= 0.30:
		health_bar.color = Color(1.0, 0.24, 0.40, 1.0)
		health_title.text = "CORE CRITICAL // PRESS [R] TO HEAL!"
		health_title.add_theme_color_override("font_color", Color(1.0, 0.38, 0.50, 1.0))
	else:
		health_bar.color = Color(0.16, 0.92, 0.88, 1.0)
		health_title.text = "CORE INTEGRITY // [R] SUPPLEMENT"
		health_title.add_theme_color_override("font_color", Color(0.75, 0.90, 1.0, 1.0))

	if rally_hp >= 1.0:
		status_label.text = "%d / %d HP  (+%d RSV — [R] HEAL)" % [int(ceil(current_hp)), int(round(max_hp)), int(round(rally_hp))]
	elif current_hp < max_hp - 0.1:
		status_label.text = "%d / %d HP  ([R] SUPPLEMENT)" % [int(ceil(current_hp)), int(round(max_hp))]
	else:
		status_label.text = "%d / %d HP" % [int(ceil(current_hp)), int(round(max_hp))]

func update_mp(current_mp: float, max_mp: float) -> void:
	var safe_max: float = maxf(max_mp, 1.0)
	var mp_ratio: float = clampf(current_mp / safe_max, 0.0, 1.0)
	mp_bar.size = Vector2(roundf(BAR_WIDTH * mp_ratio), MP_HEIGHT)

	if mp_ratio < 0.16:
		mp_bar.color = Color(1.0, 0.44, 0.24, 1.0)
		mp_label.text = "%d / %d MP  [LOW — PARRY OR DASH!]" % [int(floor(current_mp)), int(round(max_mp))]
		mp_label.add_theme_color_override("font_color", Color(1.0, 0.64, 0.36, 1.0))
	else:
		mp_bar.color = Color(0.24, 0.58, 1.0, 1.0)
		mp_label.text = "%d / %d MP" % [int(floor(current_mp)), int(round(max_mp))]
		mp_label.add_theme_color_override("font_color", Color(0.54, 0.82, 1.0, 0.98))

func update_overcharge(current_charge: float, max_charge: float) -> void:
	var ratio: float = clampf(current_charge / maxf(max_charge, 1.0), 0.0, 1.0)
	overcharge_bar.size = Vector2(roundf(BAR_WIDTH * ratio), CHARGE_HEIGHT)
	_nova_ready = ratio >= 0.999
	if _nova_ready:
		charge_label.text = "KINETIC NOVA READY! PRESS [Q / F]"
		charge_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.28, 1.0))
	else:
		overcharge_bar.color = Color(0.28, 0.86, 1.0, 1.0)
		charge_label.text = "OVERCHARGE [Q/F]: %d%%" % int(round(ratio * 100.0))
		charge_label.add_theme_color_override("font_color", Color(0.52, 0.90, 1.0, 0.92))

func update_wave(wave_num: int, total_waves: int, enemies_alive: int, is_boss_wave: bool = false) -> void:
	if is_boss_wave:
		wave_label.text = "WAVE %d / %d // BOSS ENCOUNTER" % [wave_num, total_waves]
		wave_label.add_theme_color_override("font_color", Color(1.0, 0.44, 0.62, 1.0))
	else:
		wave_label.text = "WAVE %d / %d" % [wave_num, total_waves]
		wave_label.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0, 1.0))
	enemies_label.text = "HOSTILES ACTIVE: %d" % enemies_alive
	enemies_label.add_theme_color_override("font_color", Color(0.68, 0.86, 0.98, 0.95))
	hint_label.text = "[WASD] Move  |  [LMB/J] Fire & Parry  |  [Space/RMB] Dash  |  [R] Heal Skill (MP)  |  [Shift/E] Recall  |  [Q/F] Nova  |  Pellet Ball Hits All!"

func update_infinite_wave(wave_num: int, enemies_alive: int, atk_mult: float, ball_dmg: float, is_boss_wave: bool = false, hp_mult: float = 1.0) -> void:
	if is_boss_wave and wave_num % 25 == 0:
		wave_label.text = "∞ WAVE %d // APEX SOVEREIGN" % wave_num
		wave_label.add_theme_color_override("font_color", Color(1.0, 0.30, 0.88, 1.0))
	elif is_boss_wave:
		wave_label.text = "∞ WAVE %d // ABYSSAL BOSS" % wave_num
		wave_label.add_theme_color_override("font_color", Color(1.0, 0.36, 0.72, 1.0))
	else:
		wave_label.text = "∞ WAVE %d // ENDLESS RIFT" % wave_num
		wave_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.34, 1.0))
	var atk_pct: int = int(round((atk_mult - 1.0) * 100.0))
	var hp_pct: int = int(round((hp_mult - 1.0) * 100.0))
	var ball_i: int = int(round(ball_dmg))
	enemies_label.text = "FOES: %d  •  HP +%d%%  •  ATK +%d%%  •  BALL -%d HP" % [enemies_alive, hp_pct, atk_pct, ball_i]
	enemies_label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.42, 0.98))
	hint_label.text = "[WASD] Move  |  [LMB/J] Fire & Parry  |  [Space/RMB] Dash  |  [R] Heal Skill (MP)  |  [Shift/E] Safe Recall  |  [Q/F] Nova  |  BALL HURT: -%d HP!" % ball_i

func update_score(score: int) -> void:
	score_label.text = "SCORE: %07d" % score

func update_combo(combo_mult: float, timer_ratio: float) -> void:
	if combo_mult <= 1.02 or timer_ratio <= 0.01:
		combo_label.text = "STYLE COMBO: x1.0"
		combo_label.add_theme_color_override("font_color", Color(0.62, 0.74, 0.88, 0.75))
		combo_bar.size = Vector2(0.0, 6.0)
	else:
		combo_label.text = "STYLE COMBO: x%.1f!" % combo_mult
		var hot_col: Color = Color(1.0, 0.42, 0.78, 1.0) if combo_mult >= 3.0 else Color(1.0, 0.86, 0.26, 1.0)
		combo_label.add_theme_color_override("font_color", hot_col)
		combo_bar.color = hot_col
		combo_bar.size = Vector2(roundf(COMBO_BAR_WIDTH * clampf(timer_ratio, 0.0, 1.0)), 6.0)

func update_orb_tier(tier: int, tier_color: Color, max_cap: int = 5) -> void:
	var suffix: String = "BOUNCE"
	if tier >= 8:
		suffix = "COSMIC!!"
	elif tier >= 6:
		suffix = "HYPERNOVA!!"
	elif tier >= 5:
		suffix = "SUPERNOVA!"
	tier_label.text = "ORB TIER: %dx / %dx %s" % [tier, max_cap, suffix]
	tier_label.add_theme_color_override("font_color", tier_color)

	if _tier_tween != null and _tier_tween.is_valid():
		_tier_tween.kill()
	tier_label.pivot_offset = tier_label.size * 0.5
	tier_label.scale = Vector2(1.20, 1.20)
	_tier_tween = create_tween()
	_tier_tween.tween_property(tier_label, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func update_toggles(music_on: bool, crt_on: bool) -> void:
	var m_state: String = "ON" if music_on else "OFF"
	var c_state: String = "ON" if crt_on else "OFF"
	status_hint_label.text = "[M] CHIPTUNE: %s   •   [F1] CRT: %s" % [m_state, c_state]
	scanline_overlay.visible = crt_on

func update_boss_health(current_hp: float, max_hp: float, enraged: bool, boss_title: String = "OVERLORD AEGIS // CONTAINMENT WARDEN") -> void:
	boss_bar_panel.visible = current_hp > 0.0
	var ratio: float = clampf(current_hp / maxf(max_hp, 1.0), 0.0, 1.0)
	boss_bar_fill.size = Vector2(roundf(BOSS_BAR_WIDTH * ratio), BOSS_BAR_HEIGHT)
	var short_name: String = boss_title.split(" // ")[0] if boss_title.contains(" // ") else boss_title
	if enraged:
		boss_title_label.text = "%s // PHASE II OVERCLOCKED! (%d HP)" % [short_name, int(ceil(current_hp))]
		boss_title_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.24, 1.0))
		boss_bar_fill.color = Color(1.0, 0.45, 0.16, 1.0)
	else:
		boss_title_label.text = "%s (%d HP)" % [boss_title, int(ceil(current_hp))]
		boss_title_label.add_theme_color_override("font_color", Color(1.0, 0.36, 0.54, 1.0))
		boss_bar_fill.color = Color(0.96, 0.20, 0.44, 1.0)

func hide_boss_bar() -> void:
	boss_bar_panel.visible = false

func show_banner(message: String, tint: Color = Color(0.25, 0.95, 1.0, 1.0)) -> void:
	banner_label.text = message
	banner_label.add_theme_color_override("font_color", tint)
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	banner_label.pivot_offset = banner_label.size * 0.5
	banner_label.scale = Vector2(0.76, 0.76)
	banner_label.modulate.a = 1.0

	_banner_tween = create_tween()
	_banner_tween.tween_property(banner_label, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_banner_tween.tween_interval(1.30)
	_banner_tween.tween_property(banner_label, "modulate:a", 0.0, 0.34)

func present_upgrade_choices(choices: Array[Dictionary]) -> void:
	_current_choices = choices
	_upgrade_modal_active = true
	upgrade_overlay.visible = true
	var has_mythic: bool = false
	for entry_chk: Dictionary in choices:
		if bool(entry_chk.get("infinite_only", false)):
			has_mythic = true
			break

	if has_mythic:
		upgrade_title.text = "✦ MYTHIC RIFT DETECTED // CHOOSE AUGMENT ✦"
		upgrade_title.add_theme_color_override("font_color", Color(1.0, 0.48, 0.88, 1.0))
		upgrade_subtitle.text = "Click a Cartridge or press [1]  [2]  [3] — Exclusive Infinite-Mode Mythic Augment Discovered!"
	else:
		upgrade_title.text = "WAVE CLEARED // CHOOSE AUGMENT OR HERO SPECIAL"
		upgrade_title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.28, 1.0))
		upgrade_subtitle.text = "Click a Cartridge or press [1]  [2]  [3] — Multi-Volley & Hero Specials Available!"

	for old_child: Node in card_row.get_children():
		old_child.queue_free()

	for idx: int in range(choices.size()):
		var entry: Dictionary = choices[idx]
		var card: PanelContainer = _create_upgrade_card(idx + 1, entry)
		card_row.add_child(card)

func _create_upgrade_card(slot_num: int, entry: Dictionary) -> PanelContainer:
	var upg_id: String = str(entry.get("id", ""))
	var upg_title: String = str(entry.get("title", "AUGMENT"))
	var upg_desc: String = str(entry.get("desc", ""))
	var badge_txt: String = str(entry.get("badge", "CORE AUGMENT"))
	var stack_txt: String = str(entry.get("stack_info", ""))
	var is_mythic: bool = bool(entry.get("infinite_only", false))
	var is_hero_special: bool = str(entry.get("char_id", "")) != ""
	var accent: Color = entry.get("accent", Color(0.28, 0.92, 1.0, 1.0))

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(288.0, 326.0)

	var box_style: StyleBoxFlat = StyleBoxFlat.new()
	if is_mythic:
		box_style.bg_color = Color(0.19, 0.07, 0.24, 0.99)
	elif is_hero_special:
		box_style.bg_color = Color(0.11, 0.09, 0.20, 0.98)
	else:
		box_style.bg_color = Color(0.06, 0.08, 0.15, 0.98)
	box_style.border_color = accent
	var bw: int = 5 if is_mythic else (4 if is_hero_special else 3)
	box_style.border_width_left = bw
	box_style.border_width_right = bw
	box_style.border_width_top = bw
	box_style.border_width_bottom = bw
	box_style.content_margin_left = 14.0
	box_style.content_margin_right = 14.0
	box_style.content_margin_top = 12.0
	box_style.content_margin_bottom = 12.0
	panel.add_theme_stylebox_override("panel", box_style)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_BEGIN
	vbox.add_theme_constant_override("separation", 7)
	panel.add_child(vbox)

	var key_lbl: Label = Label.new()
	key_lbl.text = "[ %d ]   %s" % [slot_num, badge_txt]
	key_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var badge_col: Color = Color(1.0, 0.90, 0.30, 1.0) if (is_mythic or is_hero_special) else Color(0.75, 0.88, 1.0, 0.95)
	_style_pixel_label(key_lbl, 12, badge_col, 3)
	vbox.add_child(key_lbl)

	var icon_rect: TextureRect = TextureRect.new()
	icon_rect.texture = PixelArt.get_upgrade_icon(upg_id)
	icon_rect.custom_minimum_size = Vector2(60.0, 60.0)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(icon_rect)

	var name_lbl: Label = Label.new()
	name_lbl.text = upg_title
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style_pixel_label(name_lbl, 16, accent, 4)
	vbox.add_child(name_lbl)

	if stack_txt != "":
		var stk_lbl: Label = Label.new()
		stk_lbl.text = stack_txt
		stk_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_style_pixel_label(stk_lbl, 11, Color(0.62, 0.98, 0.84, 0.96), 3)
		vbox.add_child(stk_lbl)

	var desc_lbl: Label = Label.new()
	desc_lbl.text = upg_desc
	desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_style_pixel_label(desc_lbl, 12, Color(0.90, 0.95, 1.0, 0.96), 3)
	vbox.add_child(desc_lbl)

	var pick_btn: Button = Button.new()
	pick_btn.text = "INSTALL [%d]" % slot_num
	pick_btn.custom_minimum_size = Vector2(186.0, 36.0)
	pick_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pick_btn.add_theme_font_size_override("font_size", 14)
	pick_btn.pressed.connect(
		func() -> void:
			_select_upgrade(upg_id)
	)
	vbox.add_child(pick_btn)

	return panel

func _select_upgrade(upg_id: String) -> void:
	if not _upgrade_modal_active or upg_id == "":
		return
	_upgrade_modal_active = false
	upgrade_overlay.visible = false
	upgrade_selected.emit(upg_id)

func is_upgrade_open() -> bool:
	return _upgrade_modal_active

func show_end_modal(victory: bool, has_next_level: bool, sector_name: String, score: int, max_tier_reached: int, parries: int, hp_recovered: float, upgrades_count: int, infinite_wave_reached: int = 0, infinite_best_wave: int = 0) -> void:
	_is_pause_modal = false
	_is_next_level_modal = victory and has_next_level and infinite_wave_reached <= 0
	_upgrade_modal_active = false
	upgrade_overlay.visible = false
	overlay_panel.visible = true
	var rank: String = _compute_rank(victory or infinite_wave_reached >= 6, score, parries)

	if infinite_wave_reached > 0:
		var best_w: int = maxi(infinite_wave_reached, infinite_best_wave)
		title_label.text = "INFINITE ABYSS // WAVE %d REACHED" % infinite_wave_reached
		title_label.add_theme_color_override("font_color", Color(1.0, 0.44, 0.86, 1.0))
		subtitle_label.text = "Best Infinite Wave: W%d  •  Rank %s" % [best_w, rank]
		action_button.text = "NEW INFINITE RUN [T / CLICK]"
		menu_button.text = "START PAGE / HEROES"
		stats_label.text = (
			"INFINITE WAVE REACHED: %d (BEST: %d)\n" % [infinite_wave_reached, best_w]
			+ "FINAL SCORE: %d\n" % score
			+ "PEAK ORB TIER: %dx\n" % max_tier_reached
			+ "PROJECTILES PARRIED: %d\n" % parries
			+ "CORE HP SUPPLEMENTED: %d HP  •  AUGMENTS: %d" % [int(round(hp_recovered)), upgrades_count]
		)
		action_button.grab_focus()
		return

	if victory and has_next_level:
		title_label.text = "%s CLEARED!" % sector_name
		title_label.add_theme_color_override("font_color", Color(0.32, 1.0, 0.78, 1.0))
		subtitle_label.text = "Score & Installed Augments Carry Forward — Rank %s" % rank
		action_button.text = "NEXT LEVEL ► [CLICK]"
	elif victory:
		title_label.text = "CAMPAIGN COMPLETE // YOU BOUNCED BACK!"
		title_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.28, 1.0))
		subtitle_label.text = "Oblivion Sovereign & All %d Sectors Shattered — Rank %s" % [GameData.LEVELS.size(), rank]
		action_button.text = "REPLAY SECTOR [T]"
	else:
		title_label.text = "CORE SHATTERED"
		title_label.add_theme_color_override("font_color", Color(1.0, 0.30, 0.44, 1.0))
		subtitle_label.text = "Momentum Lost — Retry Sector or Switch Loadout!"
		action_button.text = "BOUNCE BACK [T / CLICK]"

	menu_button.text = "START PAGE / HEROES"
	stats_label.text = (
		"SCORE: %d\n" % score
		+ "PEAK ORB TIER: %dx\n" % max_tier_reached
		+ "PROJECTILES PARRIED: %d\n" % parries
		+ "CORE HP SUPPLEMENTED: %d HP\n" % int(round(hp_recovered))
		+ "AUGMENTS INSTALLED: %d" % upgrades_count
	)
	action_button.grab_focus()

func show_pause_modal(paused: bool) -> void:
	if not paused:
		if _is_pause_modal:
			overlay_panel.visible = false
			_is_pause_modal = false
		return
	_is_pause_modal = true
	_is_next_level_modal = false
	overlay_panel.visible = true
	title_label.text = "SYSTEM PAUSED"
	title_label.add_theme_color_override("font_color", Color(0.35, 0.92, 1.0, 1.0))
	subtitle_label.text = "[ESC / P] Resume   •   [R] Core Supplement   •   [M] Music   •   [F1] CRT   •   [T] Restart"
	stats_label.text = (
		"• Core Integrity NEVER auto-heals — press [R] (costs MP) to supplement Core Integrity!\n"
		+ "• Pellet Ball deals -5 HP hurt & pellets out BOTH Enemies and Players — slam foes into walls!\n"
		+ "• Raid Bosses boast 10x HP & +75% Bullet-Hell Barrage — parry bolts to fuel MP & Reserve!"
	)
	action_button.text = "RESUME [CLICK / ESC]"
	menu_button.text = "START PAGE / HEROES"
	action_button.grab_focus()

func hide_modal() -> void:
	_is_pause_modal = false
	_is_next_level_modal = false
	_upgrade_modal_active = false
	upgrade_overlay.visible = false
	overlay_panel.visible = false

func _compute_rank(victory: bool, score: int, parries: int) -> String:
	if not victory:
		return "C"
	if score >= 12000 and parries >= 6:
		return "S+"
	if score >= 7500 and parries >= 4:
		return "S"
	if score >= 4200:
		return "A"
	return "B"

func _on_action_button_pressed() -> void:
	if _is_pause_modal:
		get_tree().paused = false
		hide_modal()
		return
	if _is_next_level_modal:
		next_level_requested.emit()
		return
	retry_requested.emit()

func _on_menu_button_pressed() -> void:
	get_tree().paused = false
	menu_requested.emit()
