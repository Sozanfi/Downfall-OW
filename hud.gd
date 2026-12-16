extends CanvasLayer

const IconFactory = preload("res://scripts/icon_factory.gd")

const COL_BG := Color(0.06, 0.09, 0.13, 0.94)
const COL_CARD := Color(0.11, 0.15, 0.22, 0.96)
const COL_CARD_BUILT := Color(0.10, 0.20, 0.16, 0.96)
const COL_CARD_WAR := Color(0.24, 0.10, 0.10, 0.96)
const COL_GOLD := Color(0.84, 0.67, 0.34)
const COL_GOLD_HI := Color(0.98, 0.89, 0.65)
const COL_CRIMSON := Color(0.62, 0.15, 0.12, 0.96)
const COL_GREEN := Color(0.16, 0.44, 0.23, 0.96)
const COL_BLUE := Color(0.15, 0.36, 0.58, 0.96)
const COL_GHOST := Color(0.13, 0.18, 0.26, 0.92)
const COL_DANGER := Color(0.52, 0.13, 0.11, 0.96)

# Hub UI
var hub_root: ColorRect
var hub_mode_box: VBoxContainer
var hub_slot_grid: GridContainer
var hub_mode_title: Label
var selected_mode: String = "offline"

# New Campaign Modal
var new_modal: ColorRect
var nm_title: Label
var nm_kingdom: LineEdit
var nm_ruler: LineEdit
var nm_diff: OptionButton
var nm_room_wrap: VBoxContainer
var nm_room: LineEdit
var pending_slot_idx: int = 1

# Game HUD
var hud_root: Control
var lbl_kingdom: Label
var lbl_ruler: Label
var res_labels: Dictionary = {}
var lbl_turn: Label
var btn_time: Button
var btn_sfx: Button
var lbl_status: Label
var btn_end_turn: Button

# Strategy Drawer
var drawer_panel: PanelContainer
var drawer_title: Label
var drawer_filters: HBoxContainer
var drawer_grid: GridContainer
var drawer_banner: Label
var active_tab: String = ""
var build_filter: String = "all"
var tech_filter: String = "all"
var diplo_filter: String = "all"

# 3D Tap Inspector
var inspect_panel: PanelContainer
var inspect_title: Label
var inspect_body: Label
var inspect_actions: VBoxContainer
var current_inspect: Dictionary = {}

# Modals (Pause, Battle Report, Victory, Multiplayer Sync) & Toast
var pause_modal: ColorRect
var battle_modal: ColorRect
var battle_title: Label
var battle_body: Label
var victory_modal: ColorRect
var victory_title: Label
var victory_body: Label
var mp_modal: ColorRect
var mp_status_lbl: Label
var mp_ip_edit: LineEdit
var mp_pkt_edit: LineEdit
var toast_panel: PanelContainer
var toast_lbl: Label
var toast_timer: float = 0.0
var hud_fps_timer: float = 0.0

func _ready() -> void:
	_build_hub_ui()
	_build_game_hud()
	_build_modals_and_toast()

	GameState.campaign_loaded.connect(_on_campaign_loaded)
	GameState.campaign_closed.connect(_on_campaign_closed)
	GameState.state_changed.connect(_refresh_game_hud)
	GameState.pause_changed.connect(_on_pause_changed)
	GameState.toast_requested.connect(_show_toast)
	GameState.inspect_requested.connect(_show_inspector)
	GameState.battle_report_requested.connect(_show_battle_report)
	GameState.victory_reached.connect(_show_victory_modal)
	NetSync.sync_status_changed.connect(_on_net_status)

	_show_hub()

func _process(delta: float) -> void:
	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0:
			toast_panel.visible = false
	if GameState.is_in_campaign() and not GameState.is_paused:
		hud_fps_timer += delta
		if hud_fps_timer >= 0.5:
			hud_fps_timer = 0.0
			_refresh_status_card()

func _sb(bg: Color, border: Color, rad: int = 7, pad_x: int = 8, pad_y: int = 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(rad)
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y
	return s

func _mk_btn(txt: String, bg: Color, border: Color = COL_GOLD, icon_k: String = "", min_sz: Vector2 = Vector2(0, 32)) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = min_sz
	b.add_theme_stylebox_override("normal", _sb(bg, border, 6, 8, 4))
	b.add_theme_stylebox_override("hover", _sb(bg.lightened(0.12), COL_GOLD_HI, 6, 8, 4))
	b.add_theme_stylebox_override("pressed", _sb(bg.darkened(0.12), COL_GOLD_HI, 6, 8, 4))
	b.add_theme_color_override("font_color", Color(0.98, 0.95, 0.86))
	b.add_theme_font_size_override("font_size", 12)
	if icon_k != "":
		b.icon = IconFactory.get_icon(icon_k)
	return b

# ==============================================================================
# CAMPAIGN HUB (12 MULTI-SLOT SAVES)
# ==============================================================================
func _build_hub_ui() -> void:
	hub_root = ColorRect.new()
	hub_root.color = Color(0.05, 0.07, 0.11, 0.92)
	hub_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(hub_root)

	var main_v := VBoxContainer.new()
	main_v.set_anchors_preset(Control.PRESET_FULL_RECT)
	main_v.offset_left = 18; main_v.offset_top = 14; main_v.offset_right = -18; main_v.offset_bottom = -14
	main_v.add_theme_constant_override("separation", 12)
	hub_root.add_child(main_v)

	var hd_panel := PanelContainer.new()
	hd_panel.add_theme_stylebox_override("panel", _sb(COL_CARD, COL_GOLD, 9, 14, 10))
	main_v.add_child(hd_panel)
	var hd_h := HBoxContainer.new()
	hd_h.add_theme_constant_override("separation", 12)
	hd_panel.add_child(hd_h)
	var crest := TextureRect.new()
	crest.texture = IconFactory.get_icon("crown")
	crest.custom_minimum_size = Vector2(38, 38)
	crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hd_h.add_child(crest)
	var title_v := VBoxContainer.new()
	var h1 := Label.new()
	h1.text = "KINGDOM OF DAWNFALL — COMPLETE 4X EDITION (STAGES 1–10)"
	h1.add_theme_font_size_override("font_size", 19)
	h1.add_theme_color_override("font_color", COL_GOLD_HI)
	var h2 := Label.new()
	h2.text = "Native Godot 4.3 · Land Sieges · Naval Invasions · AI Kingdoms (3–14) · Diplomacy · Multiplayer Sync · Procedural Audio"
	h2.add_theme_font_size_override("font_size", 12)
	h2.add_theme_color_override("font_color", Color(0.70, 0.76, 0.84))
	title_v.add_child(h1); title_v.add_child(h2)
	hd_h.add_child(title_v)

	var body_h := HBoxContainer.new()
	body_h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_h.add_theme_constant_override("separation", 14)
	main_v.add_child(body_h)

	var rail_panel := PanelContainer.new()
	rail_panel.custom_minimum_size = Vector2(240, 0)
	rail_panel.add_theme_stylebox_override("panel", _sb(COL_BG, COL_GOLD, 9, 10, 10))
	body_h.add_child(rail_panel)
	hub_mode_box = VBoxContainer.new()
	hub_mode_box.add_theme_constant_override("separation", 8)
	rail_panel.add_child(hub_mode_box)

	var stage_v := VBoxContainer.new()
	stage_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_v.add_theme_constant_override("separation", 8)
	body_h.add_child(stage_v)

	hub_mode_title = Label.new()
	hub_mode_title.add_theme_font_size_override("font_size", 16)
	hub_mode_title.add_theme_color_override("font_color", COL_GOLD_HI)
	stage_v.add_child(hub_mode_title)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_v.add_child(sc)
	hub_slot_grid = GridContainer.new()
	hub_slot_grid.columns = 2
	hub_slot_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hub_slot_grid.add_theme_constant_override("h_separation", 12)
	hub_slot_grid.add_theme_constant_override("v_separation", 12)
	sc.add_child(hub_slot_grid)

func _show_hub() -> void:
	hub_root.visible = true
	hud_root.visible = false
	pause_modal.visible = false
	inspect_panel.visible = false
	battle_modal.visible = false
	victory_modal.visible = false
	mp_modal.visible = false
	_refresh_hub()

func _refresh_hub() -> void:
	for ch in hub_mode_box.get_children(): ch.queue_free()
	var m_hd := Label.new()
	m_hd.text = "CAMPAIGN MODES"
	m_hd.add_theme_color_override("font_color", COL_GOLD)
	hub_mode_box.add_child(m_hd)

	for m in GameState.MODES:
		var mid: String = str(m["id"])
		var is_sel: bool = mid == selected_mode
		var ic_k: String = "crown" if mid == "offline" else ("scouts" if mid == "online" else "multiplayer")
		var btn: Button = _mk_btn("%s\n%s" % [m["name"], m["sub"]], Color(0.45, 0.32, 0.12) if is_sel else COL_CARD, COL_GOLD_HI if is_sel else COL_GOLD, ic_k, Vector2(215, 58))
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.pressed.connect(func():
			AudioFX.play("click")
			selected_mode = mid
			_refresh_hub()
		)
		hub_mode_box.add_child(btn)

	var info_lbl := Label.new()
	info_lbl.text = "\nNative Android JSON Saves\n12 Isolated Campaign Slots\nLAN + Turn-Code Sync Ready"
	info_lbl.add_theme_font_size_override("font_size", 12)
	info_lbl.add_theme_color_override("font_color", Color(0.62, 0.86, 0.68))
	hub_mode_box.add_child(info_lbl)

	for ch in hub_slot_grid.get_children(): ch.queue_free()
	hub_mode_title.text = "%s — 4 ISOLATED SLOTS" % selected_mode.to_upper()
	var slots: Array = GameState.list_slots_for_mode(selected_mode)
	for s in slots:
		var sidx: int = int(s["slot_index"])
		var skey: String = str(s["slot_key"])
		var rec: Dictionary = s["data"]
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(0, 148)
		card.add_theme_stylebox_override("panel", _sb(COL_CARD if not rec.is_empty() else COL_BG, COL_GOLD if not rec.is_empty() else Color(0.35, 0.42, 0.52), 8, 12, 10))
		hub_slot_grid.add_child(card)
		var cv := VBoxContainer.new(); cv.add_theme_constant_override("separation", 6); card.add_child(cv)

		if rec.is_empty():
			var el := Label.new()
			el.text = "EMPTY SLOT %d\nTap to found a new %s realm" % [sidx, selected_mode]
			el.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			el.size_flags_vertical = Control.SIZE_EXPAND_FILL
			el.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			el.add_theme_color_override("font_color", Color(0.68, 0.74, 0.82))
			cv.add_child(el)
			var create_b: Button = _mk_btn("+ NEW REALM (SLOT %d)" % sidx, COL_GREEN, Color(0.45, 0.85, 0.52), "build", Vector2(0, 38))
			create_b.pressed.connect(func(): _open_new_modal(sidx))
			cv.add_child(create_b)
		else:
			var seas_name: String = str(GameState.SEASONS[int(rec.get("season_index", 0)) % 4]["name"])
			var top_l := Label.new()
			top_l.text = "%s  [%s #%d]" % [rec.get("kingdom_name", "Dawnfall"), selected_mode.to_upper(), sidx]
			top_l.add_theme_font_size_override("font_size", 15)
			top_l.add_theme_color_override("font_color", COL_GOLD_HI)
			cv.add_child(top_l)

			var rcode: String = str(rec.get("room_code", ""))
			var room_str: String = (" · Room: " + rcode) if rcode != "" else ""
			var sub_l := Label.new()
			sub_l.text = "Ruler: %s%s\nYear %d · Season %d (%s) · %d Kingdoms" % [
				rec.get("ruler_name", "King"), room_str,
				int(rec.get("year", 1)), int(rec.get("turn", 1)), seas_name, int(rec.get("kingdoms_count", 10))
			]
			sub_l.add_theme_font_size_override("font_size", 12)
			cv.add_child(sub_l)

			var res_d: Dictionary = rec.get("res", {})
			var rl := Label.new()
			rl.text = "Gold %d | Timber %d | Stone %d | Iron %d | Food %d" % [
				int(res_d.get("gold", 0)), int(res_d.get("timber", 0)), int(res_d.get("stone", 0)), int(res_d.get("iron", 0)), int(res_d.get("food", 0))
			]
			rl.add_theme_font_size_override("font_size", 11)
			rl.add_theme_color_override("font_color", Color(0.75, 0.85, 0.78))
			cv.add_child(rl)

			var act_h := HBoxContainer.new(); act_h.add_theme_constant_override("separation", 8); cv.add_child(act_h)
			var load_b: Button = _mk_btn("LOAD REALM", COL_GREEN, Color(0.45, 0.85, 0.52), "", Vector2(0, 34))
			load_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			load_b.pressed.connect(func(): GameState.load_slot(skey))
			var del_b: Button = _mk_btn("DEL", COL_DANGER, Color(0.92, 0.45, 0.42), "", Vector2(56, 34))
			del_b.pressed.connect(func():
				GameState.delete_slot(skey)
				_refresh_hub()
				_show_toast("Cleared save slot")
			)
			act_h.add_child(load_b); act_h.add_child(del_b)

# ==============================================================================
# 4-ZONE LANDSCAPE HUD (ZERO BOTTOM BAR!)
# ==============================================================================
func _build_game_hud() -> void:
	hud_root = Control.new()
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.visible = false
	add_child(hud_root)

	# --- ZONE 1: NON-OVERLAPPING TOP BAR ---
	var top_bar := HBoxContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 10; top_bar.offset_top = 8; top_bar.offset_right = -10; top_bar.offset_bottom = 54
	top_bar.add_theme_constant_override("separation", 6)
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(top_bar)

	var k_pan := PanelContainer.new()
	k_pan.add_theme_stylebox_override("panel", _sb(COL_BG, COL_GOLD, 7, 8, 3))
	top_bar.add_child(k_pan)
	var k_h := HBoxContainer.new(); k_h.add_theme_constant_override("separation", 6); k_pan.add_child(k_h)
	var k_ic := TextureRect.new(); k_ic.texture = IconFactory.get_icon("crown"); k_ic.custom_minimum_size = Vector2(24, 24); k_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; k_h.add_child(k_ic)
	var k_v := VBoxContainer.new()
	lbl_kingdom = Label.new(); lbl_kingdom.add_theme_font_size_override("font_size", 12); lbl_kingdom.add_theme_color_override("font_color", COL_GOLD_HI)
	lbl_ruler = Label.new(); lbl_ruler.add_theme_font_size_override("font_size", 10); lbl_ruler.add_theme_color_override("font_color", Color(0.74, 0.80, 0.88))
	k_v.add_child(lbl_kingdom); k_v.add_child(lbl_ruler)
	k_h.add_child(k_v)

	var r_pan := PanelContainer.new()
	r_pan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_pan.add_theme_stylebox_override("panel", _sb(COL_BG, COL_GOLD, 7, 8, 3))
	top_bar.add_child(r_pan)
	var r_h := HBoxContainer.new(); r_h.alignment = BoxContainer.ALIGNMENT_CENTER; r_h.add_theme_constant_override("separation", 12); r_pan.add_child(r_h)
	for rk in ["gold", "timber", "stone", "iron", "food"]:
		var cell := HBoxContainer.new(); cell.add_theme_constant_override("separation", 4)
		var ic := TextureRect.new(); ic.texture = IconFactory.get_icon(rk); ic.custom_minimum_size = Vector2(20, 20); ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; cell.add_child(ic)
		var cv := VBoxContainer.new()
		var val_l := Label.new(); val_l.add_theme_font_size_override("font_size", 12)
		var inc_l := Label.new(); inc_l.add_theme_font_size_override("font_size", 10)
		cv.add_child(val_l); cv.add_child(inc_l)
		cell.add_child(cv); r_h.add_child(cell)
		res_labels[rk] = {"val": val_l, "inc": inc_l}

	var t_pan := PanelContainer.new()
	t_pan.add_theme_stylebox_override("panel", _sb(COL_BG, COL_GOLD, 7, 8, 3))
	top_bar.add_child(t_pan)
	lbl_turn = Label.new(); lbl_turn.add_theme_font_size_override("font_size", 11); lbl_turn.add_theme_color_override("font_color", COL_GOLD_HI)
	t_pan.add_child(lbl_turn)

	btn_time = _mk_btn("Day", COL_GHOST, COL_GOLD, "", Vector2(58, 34))
	btn_time.pressed.connect(func(): GameState.cycle_time_mode())
	top_bar.add_child(btn_time)

	btn_sfx = _mk_btn("SFX", COL_GHOST, COL_GOLD, "", Vector2(46, 34))
	btn_sfx.pressed.connect(func():
		var m: bool = AudioFX.toggle_mute()
		btn_sfx.text = "Mute" if m else "SFX"
		_show_toast("Audio Muted" if m else "Audio Enabled")
	)
	top_bar.add_child(btn_sfx)

	var btn_mp: Button = _mk_btn("Sync", COL_BLUE, Color(0.48, 0.75, 0.96), "", Vector2(50, 34))
	btn_mp.pressed.connect(func():
		AudioFX.play("click")
		mp_modal.visible = true
	)
	top_bar.add_child(btn_mp)

	var btn_log: Button = _mk_btn("Log", COL_GHOST, COL_GOLD, "", Vector2(42, 34))
	btn_log.pressed.connect(func(): _toggle_drawer("log"))
	top_bar.add_child(btn_log)

	var btn_cap: Button = _mk_btn("Cap", COL_GHOST, COL_GOLD, "", Vector2(42, 34))
	btn_cap.pressed.connect(func():
		var rig = get_parent().get_node_or_null("CameraRig")
		if rig != null: rig.recenter()
		_show_toast("Centered on Dawnfall Capital")
	)
	top_bar.add_child(btn_cap)

	var btn_pause: Button = _mk_btn("||", COL_GHOST, COL_GOLD, "", Vector2(36, 34))
	btn_pause.pressed.connect(func(): GameState.set_paused(not GameState.is_paused))
	top_bar.add_child(btn_pause)

	# --- ZONE 2: LEFT 6-TAB ICON RAIL (BUILD / SUPPLY / ARMY / SCOUTS / TECH / DIPLO) ---
	var left_rail := VBoxContainer.new()
	left_rail.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	left_rail.offset_left = 10; left_rail.offset_top = -175; left_rail.offset_right = 122; left_rail.offset_bottom = 175
	left_rail.add_theme_constant_override("separation", 6)
	hud_root.add_child(left_rail)

	for tab in [
		["build",  "BUILD",  "build"],
		["supply", "SUPPLY", "supply"],
		["army",   "ARMY",   "army"],
		["scouts", "SCOUTS", "scouts"],
		["tech",   "TECH",   "tech"],
		["diplo",  "DIPLO",  "diplomacy"],
	]:
		var tid: String = str(tab[0])
		var b: Button = _mk_btn(str(tab[1]), COL_BG, COL_GOLD, str(tab[2]), Vector2(108, 48))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(func():
			AudioFX.play("click")
			_toggle_drawer(tid)
		)
		left_rail.add_child(b)

	# --- CONTEXTUAL SLIDE-OUT STRATEGY DRAWER ---
	drawer_panel = PanelContainer.new()
	drawer_panel.visible = false
	drawer_panel.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	drawer_panel.offset_left = 128; drawer_panel.offset_top = 62; drawer_panel.offset_right = 665; drawer_panel.offset_bottom = -12
	drawer_panel.add_theme_stylebox_override("panel", _sb(COL_BG, COL_GOLD, 9, 10, 8))
	hud_root.add_child(drawer_panel)

	var dv := VBoxContainer.new(); dv.add_theme_constant_override("separation", 7); drawer_panel.add_child(dv)
	var dh := HBoxContainer.new()
	drawer_title = Label.new(); drawer_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL; drawer_title.add_theme_font_size_override("font_size", 15); drawer_title.add_theme_color_override("font_color", COL_GOLD_HI)
	var xbtn: Button = _mk_btn("X", COL_GHOST, COL_GOLD, "", Vector2(34, 28))
	xbtn.pressed.connect(func(): _toggle_drawer(""))
	dh.add_child(drawer_title); dh.add_child(xbtn); dv.add_child(dh)

	drawer_banner = Label.new(); drawer_banner.add_theme_font_size_override("font_size", 12); drawer_banner.add_theme_color_override("font_color", Color(0.68, 0.88, 0.74)); dv.add_child(drawer_banner)
	drawer_filters = HBoxContainer.new(); drawer_filters.add_theme_constant_override("separation", 6); dv.add_child(drawer_filters)

	var d_sc := ScrollContainer.new(); d_sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; dv.add_child(d_sc)
	drawer_grid = GridContainer.new(); drawer_grid.columns = 2; drawer_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	drawer_grid.add_theme_constant_override("h_separation", 8); drawer_grid.add_theme_constant_override("v_separation", 8)
	d_sc.add_child(drawer_grid)

	# --- ZONE 3: RIGHT RAIL (REALM OVERVIEW + MANUAL END TURN) ---
	var st_pan := PanelContainer.new()
	st_pan.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	st_pan.offset_left = -232; st_pan.offset_top = 62; st_pan.offset_right = -10; st_pan.offset_bottom = 246
	st_pan.add_theme_stylebox_override("panel", _sb(COL_BG, COL_GOLD, 8, 10, 8))
	hud_root.add_child(st_pan)
	lbl_status = Label.new(); lbl_status.add_theme_font_size_override("font_size", 11)
	st_pan.add_child(lbl_status)

	btn_end_turn = _mk_btn("END TURN -> S2", COL_CRIMSON, COL_GOLD_HI, "", Vector2(190, 54))
	btn_end_turn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	btn_end_turn.offset_left = -200; btn_end_turn.offset_top = -66; btn_end_turn.offset_right = -10; btn_end_turn.offset_bottom = -12
	btn_end_turn.add_theme_font_size_override("font_size", 15)
	btn_end_turn.pressed.connect(func(): GameState.end_turn())
	hud_root.add_child(btn_end_turn)

	# --- DIRECT 3D MAP TAP INSPECTOR ---
	inspect_panel = PanelContainer.new()
	inspect_panel.visible = false
	inspect_panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	inspect_panel.offset_left = -335; inspect_panel.offset_top = -10; inspect_panel.offset_right = -10; inspect_panel.offset_bottom = 220
	inspect_panel.add_theme_stylebox_override("panel", _sb(Color(0.07, 0.11, 0.17, 0.97), COL_GOLD_HI, 9, 12, 10))
	hud_root.add_child(inspect_panel)

	var iv := VBoxContainer.new(); iv.add_theme_constant_override("separation", 6); inspect_panel.add_child(iv)
	var ih := HBoxContainer.new()
	inspect_title = Label.new(); inspect_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL; inspect_title.add_theme_font_size_override("font_size", 14); inspect_title.add_theme_color_override("font_color", COL_GOLD_HI)
	var ix: Button = _mk_btn("X", COL_GHOST, COL_GOLD, "", Vector2(30, 26))
	ix.pressed.connect(func(): inspect_panel.visible = false)
	ih.add_child(inspect_title); ih.add_child(ix); iv.add_child(ih)
	inspect_body = Label.new(); inspect_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; inspect_body.add_theme_font_size_override("font_size", 12); iv.add_child(inspect_body)
	inspect_actions = VBoxContainer.new(); inspect_actions.add_theme_constant_override("separation", 6); iv.add_child(inspect_actions)

# ==============================================================================
# MODALS (NEW CAMPAIGN, PAUSE, BATTLE REPORT, VICTORY, MULTIPLAYER SYNC)
# ==============================================================================
func _make_backdrop() -> ColorRect:
	var c := ColorRect.new()
	c.color = Color(0.02, 0.04, 0.07, 0.80)
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.visible = false
	add_child(c)
	return c

func _build_modals_and_toast() -> void:
	# 1. New Campaign Modal
	new_modal = _make_backdrop()
	var nm_pan := PanelContainer.new(); nm_pan.set_anchors_preset(Control.PRESET_CENTER)
	nm_pan.offset_left = -215; nm_pan.offset_top = -185; nm_pan.offset_right = 215; nm_pan.offset_bottom = 185
	nm_pan.add_theme_stylebox_override("panel", _sb(COL_CARD, COL_GOLD_HI, 10, 16, 14)); new_modal.add_child(nm_pan)
	var nv := VBoxContainer.new(); nv.add_theme_constant_override("separation", 7); nm_pan.add_child(nv)
	nm_title = Label.new(); nm_title.add_theme_font_size_override("font_size", 15); nm_title.add_theme_color_override("font_color", COL_GOLD_HI); nv.add_child(nm_title)
	var l1 := Label.new(); l1.text = "Kingdom Name"; nv.add_child(l1)
	nm_kingdom = LineEdit.new(); nm_kingdom.text = "Kingdom of Dawnfall"; nv.add_child(nm_kingdom)
	var l2 := Label.new(); l2.text = "Ruler Title"; nv.add_child(l2)
	nm_ruler = LineEdit.new(); nm_ruler.text = "King Faizan I"; nv.add_child(nm_ruler)
	var l3 := Label.new(); l3.text = "Map Tier (AI Rival Kingdoms)"; nv.add_child(l3)
	nm_diff = OptionButton.new()
	nm_diff.add_item("Tutorial (3 Kingdoms)", 0)
	nm_diff.add_item("Easy (6 Kingdoms)", 1)
	nm_diff.add_item("Medium (10 Kingdoms)", 2)
	nm_diff.add_item("Hard (14 Kingdoms)", 3)
	nm_diff.selected = 2
	nv.add_child(nm_diff)
	nm_room_wrap = VBoxContainer.new()
	var l4 := Label.new(); l4.text = "Private Room Code"; nm_room_wrap.add_child(l4)
	nm_room = LineEdit.new(); nm_room.placeholder_text = "e.g. DAWN-4821"; nm_room_wrap.add_child(nm_room)
	nv.add_child(nm_room_wrap)
	var n_act := HBoxContainer.new(); n_act.alignment = BoxContainer.ALIGNMENT_END; n_act.add_theme_constant_override("separation", 8); nv.add_child(n_act)
	var b_can: Button = _mk_btn("Cancel", COL_GHOST); b_can.pressed.connect(func(): new_modal.visible = false)
	var b_ok: Button = _mk_btn("Found Kingdom", COL_GREEN, Color(0.45, 0.85, 0.52)); b_ok.pressed.connect(_confirm_create_campaign)
	n_act.add_child(b_can); n_act.add_child(b_ok)

	# 2. Pause Modal
	pause_modal = _make_backdrop()
	var pm_pan := PanelContainer.new(); pm_pan.set_anchors_preset(Control.PRESET_CENTER)
	pm_pan.offset_left = -180; pm_pan.offset_top = -125; pm_pan.offset_right = 180; pm_pan.offset_bottom = 125
	pm_pan.add_theme_stylebox_override("panel", _sb(COL_CARD, COL_GOLD_HI, 10, 16, 14)); pause_modal.add_child(pm_pan)
	var pv := VBoxContainer.new(); pv.add_theme_constant_override("separation", 10); pm_pan.add_child(pv)
	var ph := Label.new(); ph.text = "GAME PAUSED"; ph.add_theme_font_size_override("font_size", 17); ph.add_theme_color_override("font_color", COL_GOLD_HI); pv.add_child(ph)
	var pd := Label.new(); pd.text = "World motion & timers frozen.\nSeasons advance strictly on END TURN."; pd.add_theme_font_size_override("font_size", 12); pv.add_child(pd)
	var b_res: Button = _mk_btn("Resume Campaign", COL_GREEN, Color(0.45, 0.85, 0.52), "", Vector2(0, 36)); b_res.pressed.connect(func(): GameState.set_paused(false))
	var b_sav: Button = _mk_btn("Save & Resume", COL_BLUE, Color(0.48, 0.75, 0.96), "", Vector2(0, 36))
	b_sav.pressed.connect(func():
		GameState.save_active(); GameState.set_paused(false); _show_toast("Progress saved!")
	)
	var b_hub: Button = _mk_btn("Save & Switch Campaign Slot", COL_GHOST, COL_GOLD, "", Vector2(0, 36)); b_hub.pressed.connect(func(): GameState.return_to_hub())
	pv.add_child(b_res); pv.add_child(b_sav); pv.add_child(b_hub)

	# 3. Battle Report Modal
	battle_modal = _make_backdrop()
	var bm_pan := PanelContainer.new(); bm_pan.set_anchors_preset(Control.PRESET_CENTER)
	bm_pan.offset_left = -235; bm_pan.offset_top = -135; bm_pan.offset_right = 235; bm_pan.offset_bottom = 135
	bm_pan.add_theme_stylebox_override("panel", _sb(COL_CARD, COL_GOLD_HI, 10, 16, 14)); battle_modal.add_child(bm_pan)
	var bv := VBoxContainer.new(); bv.add_theme_constant_override("separation", 10); bm_pan.add_child(bv)
	battle_title = Label.new(); battle_title.add_theme_font_size_override("font_size", 16); battle_title.add_theme_color_override("font_color", COL_GOLD_HI); bv.add_child(battle_title)
	battle_body = Label.new(); battle_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; battle_body.size_flags_vertical = Control.SIZE_EXPAND_FILL; battle_body.add_theme_font_size_override("font_size", 13); bv.add_child(battle_body)
	var b_bok: Button = _mk_btn("Continue Command", COL_GREEN, Color(0.45, 0.85, 0.52), "", Vector2(0, 38))
	b_bok.pressed.connect(func(): battle_modal.visible = false)
	bv.add_child(b_bok)

	# 4. Victory Modal
	victory_modal = _make_backdrop()
	var vm_pan := PanelContainer.new(); vm_pan.set_anchors_preset(Control.PRESET_CENTER)
	vm_pan.offset_left = -245; vm_pan.offset_top = -145; vm_pan.offset_right = 245; vm_pan.offset_bottom = 145
	vm_pan.add_theme_stylebox_override("panel", _sb(Color(0.14, 0.11, 0.06, 0.98), COL_GOLD_HI, 12, 18, 16)); victory_modal.add_child(vm_pan)
	var vv := VBoxContainer.new(); vv.add_theme_constant_override("separation", 10); vm_pan.add_child(vv)
	victory_title = Label.new(); victory_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; victory_title.add_theme_font_size_override("font_size", 20); victory_title.add_theme_color_override("font_color", COL_GOLD_HI); vv.add_child(victory_title)
	victory_body = Label.new(); victory_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; victory_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; victory_body.size_flags_vertical = Control.SIZE_EXPAND_FILL; victory_body.add_theme_font_size_override("font_size", 13); vv.add_child(victory_body)
	var vh := HBoxContainer.new(); vh.add_theme_constant_override("separation", 10); vv.add_child(vh)
	var v_keep: Button = _mk_btn("Keep Playing (Sandbox)", COL_GREEN, Color(0.45, 0.85, 0.52), "", Vector2(0, 38)); v_keep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v_keep.pressed.connect(func(): victory_modal.visible = false)
	var v_hub: Button = _mk_btn("Campaign Hub", COL_BLUE, COL_GOLD, "", Vector2(0, 38)); v_hub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v_hub.pressed.connect(func(): GameState.return_to_hub())
	vh.add_child(v_keep); vh.add_child(v_hub)

	# 5. Multiplayer & Friends Sync Modal (ENet LAN + Mobile Turn-Code Clipboard Sync)
	mp_modal = _make_backdrop()
	var mp_pan := PanelContainer.new(); mp_pan.set_anchors_preset(Control.PRESET_CENTER)
	mp_pan.offset_left = -255; mp_pan.offset_top = -185; mp_pan.offset_right = 255; mp_pan.offset_bottom = 185
	mp_pan.add_theme_stylebox_override("panel", _sb(COL_CARD, COL_GOLD_HI, 10, 16, 14)); mp_modal.add_child(mp_pan)
	var mv := VBoxContainer.new(); mv.add_theme_constant_override("separation", 8); mp_pan.add_child(mv)
	var mh := HBoxContainer.new()
	var mtitle := Label.new(); mtitle.text = "MULTIPLAYER & FRIENDS TURN SYNC"; mtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL; mtitle.add_theme_font_size_override("font_size", 15); mtitle.add_theme_color_override("font_color", COL_GOLD_HI)
	var mx: Button = _mk_btn("X", COL_GHOST, COL_GOLD, "", Vector2(32, 28)); mx.pressed.connect(func(): mp_modal.visible = false)
	mh.add_child(mtitle); mh.add_child(mx); mv.add_child(mh)

	mp_status_lbl = Label.new(); mp_status_lbl.text = "Status: " + NetSync.status_text; mp_status_lbl.add_theme_font_size_override("font_size", 12); mp_status_lbl.add_theme_color_override("font_color", Color(0.62, 0.88, 0.68)); mv.add_child(mp_status_lbl)

	# Mobile Data Turn-Code Sync
	var ml1 := Label.new(); ml1.text = "1) Mobile Data Turn-Code Sync (Send via WhatsApp / Chat)"; ml1.add_theme_font_size_override("font_size", 12); ml1.add_theme_color_override("font_color", COL_GOLD); mv.add_child(ml1)
	var copy_b: Button = _mk_btn("Copy Current Turn Packet to Clipboard", COL_GREEN, Color(0.45, 0.85, 0.52), "multiplayer", Vector2(0, 34))
	copy_b.pressed.connect(func():
		var p: String = NetSync.copy_turn_packet_to_clipboard()
		if p != "": _show_toast("Copied Turn Packet (%d chars) — send to friend!" % p.length())
	)
	mv.add_child(copy_b)
	mp_pkt_edit = LineEdit.new(); mp_pkt_edit.placeholder_text = "Paste friend's DAWNFALL2:... Turn Packet here"; mv.add_child(mp_pkt_edit)
	var imp_b: Button = _mk_btn("Import Friend's Turn Packet", COL_BLUE, Color(0.48, 0.75, 0.96), "", Vector2(0, 32))
	imp_b.pressed.connect(func():
		if NetSync.import_turn_packet(mp_pkt_edit.text):
			mp_pkt_edit.text = ""
			mp_modal.visible = false
			_show_toast("Synced campaign turn from Friend Packet!")
		else:
			_show_toast("Invalid Turn Packet format")
	)
	mv.add_child(imp_b)

	# Direct Wi-Fi / LAN Peer Sync
	var ml2 := Label.new(); ml2.text = "2) Live Wi-Fi / LAN Room (Auto-syncs on END TURN)"; ml2.add_theme_font_size_override("font_size", 12); ml2.add_theme_color_override("font_color", COL_GOLD); mv.add_child(ml2)
	var lan_h := HBoxContainer.new(); lan_h.add_theme_constant_override("separation", 6); mv.add_child(lan_h)
	var host_b: Button = _mk_btn("Host Room", COL_GREEN, COL_GOLD, "", Vector2(105, 34))
	host_b.pressed.connect(func(): NetSync.host_room())
	mp_ip_edit = LineEdit.new(); mp_ip_edit.placeholder_text = "Host IP (e.g. 192.168.1.5)"; mp_ip_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var join_b: Button = _mk_btn("Join IP", COL_BLUE, COL_GOLD, "", Vector2(80, 34))
	join_b.pressed.connect(func(): NetSync.join_room(mp_ip_edit.text))
	var disc_b: Button = _mk_btn("Leave", COL_DANGER, COL_GOLD, "", Vector2(64, 34))
	disc_b.pressed.connect(func(): NetSync.disconnect_lan())
	lan_h.add_child(host_b); lan_h.add_child(mp_ip_edit); lan_h.add_child(join_b); lan_h.add_child(disc_b)

	# 6. Toast Notification
	toast_panel = PanelContainer.new()
	toast_panel.visible = false
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_panel.offset_left = -260; toast_panel.offset_top = 60; toast_panel.offset_right = 260; toast_panel.offset_bottom = 94
	toast_panel.add_theme_stylebox_override("panel", _sb(Color(0.06, 0.10, 0.16, 0.96), COL_GOLD_HI, 16, 14, 5))
	add_child(toast_panel)
	toast_lbl = Label.new(); toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; toast_lbl.add_theme_font_size_override("font_size", 13); toast_lbl.add_theme_color_override("font_color", COL_GOLD_HI)
	toast_panel.add_child(toast_lbl)

func _on_net_status(st: String) -> void:
	if mp_status_lbl != null:
		mp_status_lbl.text = "Status: " + st

func _show_battle_report(rep: Dictionary) -> void:
	battle_title.text = str(rep.get("title", "BATTLE REPORT"))
	battle_body.text = str(rep.get("summary", ""))
	battle_modal.visible = true

func _show_victory_modal(v_type: String, summary: String) -> void:
	victory_title.text = v_type
	victory_body.text = summary
	victory_modal.visible = true

func _open_new_modal(slot_idx: int) -> void:
	pending_slot_idx = slot_idx
	nm_title.text = "NEW %s CAMPAIGN — SLOT %d" % [selected_mode.to_upper(), slot_idx]
	nm_room_wrap.visible = selected_mode != "offline"
	nm_room.text = ("DAWN-%d" % (1000 + (Time.get_ticks_msec() % 8999))) if selected_mode == "friends" else ""
	new_modal.visible = true

func _confirm_create_campaign() -> void:
	var diff_keys: Array = ["tutorial", "easy", "medium", "hard"]
	var dk: String = str(diff_keys[clampi(nm_diff.selected, 0, 3)])
	new_modal.visible = false
	GameState.create_new_campaign(selected_mode, pending_slot_idx, nm_kingdom.text, nm_ruler.text, dk, nm_room.text.strip_edges())

func _on_campaign_loaded() -> void:
	hub_root.visible = false
	hud_root.visible = true
	active_tab = ""
	drawer_panel.visible = false
	inspect_panel.visible = false
	_refresh_game_hud()

func _on_campaign_closed() -> void:
	_show_hub()

func _on_pause_changed(p: bool) -> void:
	pause_modal.visible = p

func _show_toast(msg: String) -> void:
	toast_lbl.text = msg
	toast_panel.visible = true
	toast_timer = 2.8

# ==============================================================================
# HUD REFRESH & ALL 6 STRATEGY PANELS
# ==============================================================================
func _refresh_game_hud() -> void:
	if not GameState.is_in_campaign(): return
	var d: Dictionary = GameState.data
	var econ: Dictionary = GameState.compute_economy()
	var inc: Dictionary = econ["inc"]
	var seas: Dictionary = GameState.get_season()

	lbl_kingdom.text = str(d.get("kingdom_name", "Dawnfall"))
	lbl_ruler.text = "%s · %s #%d" % [d.get("ruler_name", "King"), str(d.get("mode", "offline")).to_upper(), int(d.get("slot_index", 1))]
	lbl_turn.text = "Y%d · S%d (%s)" % [int(d.get("year", 1)), int(d.get("turn", 1)), seas["name"]]
	btn_end_turn.text = "END TURN -> S%d" % (int(d.get("turn", 1)) + 1)

	for rk in res_labels.keys():
		var pair: Dictionary = res_labels[rk]
		var vl: Label = pair["val"]; var il: Label = pair["inc"]
		vl.text = str(int(d["res"].get(rk, 0)))
		var iv: int = int(inc.get(rk, 0))
		il.text = "%+d/t" % iv
		il.add_theme_color_override("font_color", Color(0.95, 0.42, 0.38) if iv < 0 else Color(0.45, 0.88, 0.52))

	_refresh_status_card()
	if active_tab != "": _render_drawer()
	if inspect_panel.visible and not current_inspect.is_empty(): _show_inspector(current_inspect)

func _refresh_status_card() -> void:
	if not GameState.is_in_campaign(): return
	var d: Dictionary = GameState.data
	var econ: Dictionary = GameState.compute_economy()
	btn_time.text = GameState.get_time_label()
	var rivals: Array = d.get("rivals", [])
	lbl_status.text = "REALM STATUS\nPop: %d | Def: %d\nLand: %d | Siege: %d\nNaval Fleet: %d Pwr\nTowns: %d/4 | Lake: Lv%d\nConquered: %d/%d Rivals\nAllied: %d | At War: %d\nFPS: %d | %s" % [
		int(d.get("population", 1200)), int(econ["defense"]),
		int(econ["land_power"]), int(econ["siege_power"]),
		int(econ["naval_power"]),
		int(econ["rebuilt_count"]), int(d.get("lake_palace_lv", 0)),
		int(econ["conquered_count"]), rivals.size(),
		int(econ["allied_count"]), int(econ["war_count"]),
		Engine.get_frames_per_second(), GameState.get_time_label()
	]

func _toggle_drawer(tab: String) -> void:
	if tab == "" or active_tab == tab:
		active_tab = ""
		drawer_panel.visible = false
	else:
		active_tab = tab
		drawer_panel.visible = true
		inspect_panel.visible = false
		_render_drawer()

func _clear_box(box: Node) -> void:
	for ch in box.get_children(): ch.queue_free()

func _add_card_shell(icon_k: String, title: String, subtitle: String, detail: String, bg_col: Color, border_col: Color) -> VBoxContainer:
	var pan := PanelContainer.new()
	pan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pan.add_theme_stylebox_override("panel", _sb(bg_col, border_col, 7, 8, 7))
	drawer_grid.add_child(pan)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 4); pan.add_child(v)
	var top := HBoxContainer.new(); top.add_theme_constant_override("separation", 7); v.add_child(top)
	var ic := TextureRect.new(); ic.texture = IconFactory.get_icon(icon_k); ic.custom_minimum_size = Vector2(28, 28); ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; top.add_child(ic)
	var tv := VBoxContainer.new(); tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tl := Label.new(); tl.text = title; tl.add_theme_font_size_override("font_size", 12); tl.add_theme_color_override("font_color", COL_GOLD_HI)
	var sl := Label.new(); sl.text = subtitle; sl.add_theme_font_size_override("font_size", 11); sl.add_theme_color_override("font_color", Color(0.65, 0.88, 0.72))
	tv.add_child(tl); tv.add_child(sl); top.add_child(tv)
	if detail != "":
		var dl := Label.new(); dl.text = detail; dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.add_theme_font_size_override("font_size", 11); dl.add_theme_color_override("font_color", Color(0.76, 0.82, 0.88))
		v.add_child(dl)
	return v

func _cost_str(cost: Dictionary) -> String:
	var parts: Array = []
	for k in cost.keys():
		parts.append("%s %d" % [str(k).substr(0, 1).to_upper() + str(k).substr(1, 2), int(cost[k])])
	return " · ".join(parts)

func _render_drawer() -> void:
	_clear_box(drawer_filters)
	_clear_box(drawer_grid)
	var d: Dictionary = GameState.data
	drawer_grid.columns = 2

	if active_tab == "build":
		drawer_title.text = "BUILD & UPGRADE (3D WORLD)"
		drawer_banner.text = "Build Coastal Harbor + Shipyard for Naval Invasions, or Siege Workshop for Catapults!"
		for f in [["all", "All"], ["economy", "Econ"], ["capital", "Capital"], ["defense", "Defense"], ["naval", "Naval"]]:
			var fid: String = str(f[0])
			var fb: Button = _mk_btn(str(f[1]), Color(0.48, 0.34, 0.14) if build_filter == fid else COL_GHOST, COL_GOLD_HI if build_filter == fid else COL_GOLD, "", Vector2(62, 26))
			fb.pressed.connect(func(): build_filter = fid; _render_drawer())
			drawer_filters.add_child(fb)

		for b in GameState.BUILDINGS:
			if build_filter != "all" and str(b["cat"]) != build_filter: continue
			var bid: String = str(b["id"])
			var lv: int = int(d["buildings"].get(bid, 0))
			var max_lv: int = int(b["max_lv"])
			var req_t: String = str(b.get("req_tech", ""))
			var locked: bool = req_t != "" and not GameState.has_tech(req_t)
			var cost: Dictionary = {} if lv >= max_lv else GameState.get_building_cost(b, lv + 1)
			var det: String = "Max Level" if lv >= max_lv else ("Cost: " + _cost_str(cost))
			var v: VBoxContainer = _add_card_shell(bid, str(b["name"]), "Lv %d/%d" % [lv, max_lv], det, COL_CARD_BUILT if lv > 0 else COL_CARD, Color(0.42, 0.82, 0.48) if lv > 0 else Color(0.55, 0.46, 0.28))
			if lv >= max_lv:
				var mb: Button = _mk_btn("MAXED", COL_GHOST); mb.disabled = true; v.add_child(mb)
			elif locked:
				var lb: Button = _mk_btn("Tech: " + req_t.replace("_", " ").capitalize(), COL_GHOST)
				lb.pressed.connect(func(): _toggle_drawer("tech")); v.add_child(lb)
			else:
				var act_b: Button = _mk_btn("BUILD" if lv == 0 else "UPGRADE LV %d" % (lv + 1), COL_GREEN if GameState.can_afford(cost) else COL_GHOST)
				act_b.pressed.connect(func(): GameState.build_structure(bid)); v.add_child(act_b)

	elif active_tab == "supply":
		var seas: Dictionary = GameState.get_season()
		var prices: Dictionary = GameState.get_market_prices()
		drawer_title.text = "SUPPLY SHOP & SEASONAL MARKET"
		drawer_banner.text = "%s Rates · %s" % [seas["name"], "Trade Guild -15% Active" if GameState.has_tech("trade_guilds") else "Winter raises Food & Timber"]
		for rk in ["timber", "stone", "iron", "food"]:
			var p: Dictionary = prices[rk]
			var stk: int = int(d["res"].get(rk, 0))
			var v: VBoxContainer = _add_card_shell(rk, rk.capitalize(), "Stock: %d" % stk, "Trade 50 units", COL_CARD, Color(0.55, 0.46, 0.28))
			var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 5)
			var b1: Button = _mk_btn("+50 (%dg)" % p["buy"], COL_GREEN if int(d["res"]["gold"]) >= int(p["buy"]) else COL_GHOST); b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var b2: Button = _mk_btn("-50 (+%dg)" % p["sell"], COL_BLUE if stk >= 50 else COL_GHOST); b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var key_copy: String = rk
			b1.pressed.connect(func(): GameState.trade_market(key_copy, true))
			b2.pressed.connect(func(): GameState.trade_market(key_copy, false))
			row.add_child(b1); row.add_child(b2); v.add_child(row)
		var disc: float = 0.85 if GameState.has_tech("trade_guilds") else 1.0
		for cr in GameState.SUPPLY_CRATES:
			var cid: String = str(cr["id"])
			var price: int = int(round(float(cr["cost"]) * disc))
			var v: VBoxContainer = _add_card_shell("supply", str(cr["name"]), str(cr["tag"]), "Royal Shipment", COL_CARD, Color(0.55, 0.46, 0.28))
			var cb: Button = _mk_btn("BUY · %d Gold" % price, COL_GREEN if int(d["res"]["gold"]) >= price else COL_GHOST)
			cb.pressed.connect(func(): GameState.buy_crate(cid)); v.add_child(cb)

	elif active_tab == "army":
		var econ: Dictionary = GameState.compute_economy()
		var st: String = str(d.get("army_stance", "garrison"))
		drawer_title.text = "ROYAL ARMY & NAVAL FLEET"
		drawer_banner.text = "Land: %d | Siege: %d | Naval: %d | Loc: %s" % [econ["land_power"], econ["siege_power"], econ["naval_power"], d.get("army_loc_label", "Capital")]
		var g_b: Button = _mk_btn("Garrison Capital", Color(0.48, 0.34, 0.14) if st == "garrison" else COL_GHOST, COL_GOLD, "", Vector2(130, 26))
		g_b.pressed.connect(func(): GameState.set_army_stance("garrison"))
		var f_b: Button = _mk_btn("March to Chokepoint", Color(0.48, 0.34, 0.14) if st == "field" else COL_GHOST, COL_GOLD, "", Vector2(155, 26))
		f_b.pressed.connect(func(): GameState.set_army_stance("field"))
		var w_b: Button = _mk_btn("Open War Room ->", COL_CRIMSON, COL_GOLD_HI, "", Vector2(135, 26))
		w_b.pressed.connect(func(): _toggle_drawer("diplo"))
		drawer_filters.add_child(g_b); drawer_filters.add_child(f_b); drawer_filters.add_child(w_b)

		for u in GameState.UNITS:
			var uid: String = str(u["id"])
			var qty: int = int(d["army"].get(uid, 0))
			var rb: String = str(u["req_bld"]); var rt: String = str(u["req_tech"])
			var miss_b: bool = rb != "" and int(d["buildings"].get(rb, 0)) <= 0
			var miss_t: bool = rt != "" and not GameState.has_tech(rt)
			var tag_s: String = "ATK %d · DEF %d · SIEGE %d" % [u["atk"], u["def"], u["siege"]]
			var v: VBoxContainer = _add_card_shell(uid, "%s (%d)" % [u["name"], qty], tag_s, _cost_str(u["cost"]), COL_CARD_BUILT if qty > 0 else COL_CARD, Color(0.42, 0.82, 0.48) if qty > 0 else Color(0.55, 0.46, 0.28))
			if miss_b:
				var lb: Button = _mk_btn("Build " + rb.capitalize(), COL_GHOST)
				lb.pressed.connect(func(): _toggle_drawer("build")); v.add_child(lb)
			elif miss_t:
				var lt: Button = _mk_btn("Tech: " + rt.replace("_", " ").capitalize(), COL_GHOST)
				lt.pressed.connect(func(): _toggle_drawer("tech")); v.add_child(lt)
			else:
				var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 5)
				var b1: Button = _mk_btn("+1", COL_GREEN if GameState.can_afford(u["cost"]) else COL_GHOST); b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				var b5: Button = _mk_btn("+5", COL_CRIMSON); b5.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				b1.pressed.connect(func(): GameState.recruit_unit(uid, 1))
				b5.pressed.connect(func(): GameState.recruit_unit(uid, 5))
				row.add_child(b1); row.add_child(b5); v.add_child(row)

	elif active_tab == "scouts":
		var max_s: int = 3 if GameState.has_tech("pathfinding") else 2
		var busy: int = d["scouts_active"].size()
		drawer_title.text = "SCOUT COMMAND"
		drawer_banner.text = "Scout Parties: %d/%d Ready · Explored: %d/%d" % [max_s - busy, max_s, d["scouts_done"].size(), GameState.SCOUT_REGIONS.size()]
		for r in GameState.SCOUT_REGIONS:
			var rid: String = str(r["id"])
			var done: bool = rid in d["scouts_done"]
			var active_m: Dictionary = {}
			for m in d["scouts_active"]:
				if m["id"] == rid: active_m = m
			var rt: String = str(r.get("req_tech", ""))
			var locked: bool = rt != "" and not GameState.has_tech(rt)
			var sub: String = "Scouted" if done else ("Reward: " + _cost_str(r["reward"]))
			var det: String = str(r["intel"]) if done else ("Duration: %d turn(s)" % int(r["turns"]))
			var v: VBoxContainer = _add_card_shell("scouts", str(r["name"]), sub, det, COL_CARD_BUILT if done else COL_CARD, Color(0.42, 0.82, 0.48) if done else Color(0.55, 0.46, 0.28))
			if done:
				var fb: Button = _mk_btn("Focus on Map", COL_BLUE)
				var rpos: Vector2 = r["pos"]
				fb.pressed.connect(func():
					var rig = get_parent().get_node_or_null("CameraRig")
					if rig != null: rig.focus_point(rpos, 15.0)
					_toggle_drawer("")
				)
				v.add_child(fb)
			elif not active_m.is_empty():
				var ab: Button = _mk_btn("En Route (%dt left)" % int(active_m["turns_left"]), COL_GHOST); ab.disabled = true; v.add_child(ab)
			elif locked:
				var lb: Button = _mk_btn("Tech: " + rt.capitalize(), COL_GHOST)
				lb.pressed.connect(func(): _toggle_drawer("tech")); v.add_child(lb)
			else:
				var sb: Button = _mk_btn("SEND · %d Gold" % int(r["cost"]), COL_BLUE if (busy < max_s and int(d["res"]["gold"]) >= int(r["cost"])) else COL_GHOST)
				sb.pressed.connect(func(): GameState.dispatch_scout(rid)); v.add_child(sb)

	elif active_tab == "tech":
		drawer_title.text = "TECHNOLOGY TREE (5 BRANCHES)"
		var act = d["tech_active"]
		drawer_banner.text = "Studying: %s (%dt left)" % [str(act["id"]).replace("_", " ").capitalize(), int(act["turns_left"])] if act != null else "Researched: %d / %d Technologies" % [d["techs_done"].size(), GameState.TECHS.size()]
		for br in [["all", "All"], ["agri", "Agri"], ["ind", "Ind"], ["mil", "Mil"], ["exp", "Exp"], ["gov", "Gov"]]:
			var bid: String = str(br[0])
			var bb: Button = _mk_btn(str(br[1]), Color(0.48, 0.34, 0.14) if tech_filter == bid else COL_GHOST, COL_GOLD_HI if tech_filter == bid else COL_GOLD, "", Vector2(54, 26))
			bb.pressed.connect(func(): tech_filter = bid; _render_drawer())
			drawer_filters.add_child(bb)
		for t in GameState.TECHS:
			if tech_filter != "all" and str(t["branch"]) != tech_filter: continue
			var tid: String = str(t["id"])
			var done: bool = tid in d["techs_done"]
			var is_cur: bool = act != null and str(act["id"]) == tid
			var req: String = str(t["req"])
			var locked: bool = req != "" and not GameState.has_tech(req)
			var v: VBoxContainer = _add_card_shell("tech", "%s (T%d)" % [t["name"], t["tier"]], str(t["bonus"]), "%d Gold · %d turn(s)" % [t["cost"], t["turns"]], COL_CARD_BUILT if done else COL_CARD, Color(0.42, 0.82, 0.48) if done else Color(0.55, 0.46, 0.28))
			if done:
				var db: Button = _mk_btn("RESEARCHED", COL_GHOST); db.disabled = true; v.add_child(db)
			elif is_cur:
				var cb: Button = _mk_btn("STUDYING (%dt)" % int(act["turns_left"]), COL_BLUE); cb.disabled = true; v.add_child(cb)
			elif locked:
				var lb: Button = _mk_btn("Req: " + req.replace("_", " ").capitalize(), COL_GHOST); lb.disabled = true; v.add_child(lb)
			else:
				var ok: bool = act == null and int(d["res"]["gold"]) >= int(t["cost"])
				var sb: Button = _mk_btn("STUDY · %d Gold" % int(t["cost"]), COL_GREEN if ok else COL_GHOST)
				sb.pressed.connect(func(): GameState.start_tech(tid)); v.add_child(sb)

	elif active_tab == "diplo":
		drawer_title.text = "DIPLOMACY & WAR ROOM (%d KINGDOMS)" % int(d.get("kingdoms_count", 10))
		drawer_banner.text = "Conquer all 3D Map Strongholds, Ally every Kingdom, or build a Grand Realm to Win!"
		for df in [["all", "All"], ["map", "3D Map"], ["war", "At War"], ["allied", "Allied"]]:
			var did: String = str(df[0])
			var db: Button = _mk_btn(str(df[1]), Color(0.48, 0.34, 0.14) if diplo_filter == did else COL_GHOST, COL_GOLD_HI if diplo_filter == did else COL_GOLD, "", Vector2(72, 26))
			db.pressed.connect(func(): diplo_filter = did; _render_drawer())
			drawer_filters.add_child(db)

		for rv in d.get("rivals", []):
			var st: String = str(rv["status"])
			if diplo_filter == "map" and not bool(rv["on_map"]): continue
			if diplo_filter == "war" and st != "war": continue
			if diplo_filter == "allied" and st != "allied": continue

			var rid: String = str(rv["id"])
			var is_nav: bool = bool(rv["naval"])
			var bg_c: Color = COL_CARD_BUILT if (st == "conquered" or st == "allied") else (COL_CARD_WAR if st == "war" else COL_CARD)
			var bd_c: Color = Color(0.92, 0.38, 0.34) if st == "war" else (Color(0.42, 0.85, 0.52) if (st == "conquered" or st == "allied") else COL_GOLD)
			var ic_k: String = "victory" if st == "conquered" else ("war" if st == "war" else ("alliance" if st == "allied" else ("galley" if is_nav else "diplomacy")))
			var sub: String = "%s · %s (Rel %d)" % [st.to_upper(), "Overseas Naval" if is_nav else "Land Access", int(rv["rel"])]
			var det: String = "Conquered Province (+38G/+10I per turn)" if st == "conquered" else ("Army %d · Fort %d%s" % [int(rv["army"]), int(rv["fort"]), (" · Fleet %d" % int(rv["fleet"])) if is_nav else ""])
			var v: VBoxContainer = _add_card_shell(ic_k, str(rv["name"]), sub, det, bg_c, bd_c)

			if st != "conquered":
				var r1 := HBoxContainer.new(); r1.add_theme_constant_override("separation", 4)
				var b_tr: Button = _mk_btn("Trade" if not bool(rv["trade_pact"]) else "Trading", COL_BLUE if not bool(rv["trade_pact"]) else COL_GHOST); b_tr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				b_tr.pressed.connect(func(): GameState.diplomacy_action(rid, "trade"))
				var b_al: Button = _mk_btn("Ally" if st != "allied" else "Allied", COL_GREEN if st != "allied" else COL_GHOST); b_al.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				b_al.pressed.connect(func(): GameState.diplomacy_action(rid, "alliance"))
				var b_tb: Button = _mk_btn("Tribute", COL_GHOST); b_tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				b_tb.pressed.connect(func(): GameState.diplomacy_action(rid, "tribute"))
				r1.add_child(b_tr); r1.add_child(b_al); r1.add_child(b_tb); v.add_child(r1)

				var r2 := HBoxContainer.new(); r2.add_theme_constant_override("separation", 4)
				var b_atk: Button = _mk_btn("NAVAL INVADE" if is_nav else "BESIEGE", COL_CRIMSON, COL_GOLD_HI); b_atk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				b_atk.pressed.connect(func():
					if bool(rv["on_map"]):
						var rig = get_parent().get_node_or_null("CameraRig")
						if rig != null: rig.focus_point(Vector2(float(rv["px"]), float(rv["pz"])), 18.0)
					GameState.attack_rival(rid)
				)
				r2.add_child(b_atk)
				if st == "war":
					var b_pc: Button = _mk_btn("Peace", COL_BLUE); b_pc.pressed.connect(func(): GameState.diplomacy_action(rid, "peace"))
					r2.add_child(b_pc)
				elif bool(rv["on_map"]):
					var b_foc: Button = _mk_btn("Map", COL_GHOST)
					var rp := Vector2(float(rv["px"]), float(rv["pz"]))
					b_foc.pressed.connect(func():
						var rig = get_parent().get_node_or_null("CameraRig")
						if rig != null: rig.focus_point(rp, 17.0)
						_toggle_drawer("")
					)
					r2.add_child(b_foc)
				v.add_child(r2)

	elif active_tab == "log":
		drawer_title.text = "TURN CHRONICLE"
		drawer_banner.text = "Manual turn history, wars, raids & conquests"
		drawer_grid.columns = 1
		for entry in d.get("turn_log", []):
			_add_card_shell("crown", str(entry["label"]), "", str(entry["note"]), COL_CARD, COL_GOLD)

# ==============================================================================
# DIRECT 3D MAP TAP INSPECTOR (CAPITAL, BUILDINGS, RUINS, LAKE, RIVAL CITADELS)
# ==============================================================================
func _show_inspector(info: Dictionary) -> void:
	current_inspect = info
	inspect_panel.visible = true
	_clear_box(inspect_actions)
	var t: String = str(info.get("type", ""))
	var tid: String = str(info.get("id", ""))
	inspect_title.text = str(info.get("title", "Selected Site"))
	var d: Dictionary = GameState.data

	if t == "capital":
		var lv: int = int(d.get("capital_lv", 1))
		inspect_body.text = "Dawnfall Royal Keep (Lv %d/3)\nPopulation: %d · Core stronghold." % [lv, int(d.get("population", 1200))]
		if lv < 3:
			var up_b: Button = _mk_btn("UPGRADE KEEP LV %d (%dG/%dS/%dT)" % [lv + 1, 140 * lv, 120 * lv, 100 * lv], COL_GREEN)
			up_b.pressed.connect(func(): GameState.upgrade_capital())
			inspect_actions.add_child(up_b)
		var b_open: Button = _mk_btn("Open Build Menu", COL_BLUE)
		b_open.pressed.connect(func(): _toggle_drawer("build"))
		inspect_actions.add_child(b_open)

	elif t == "building":
		for b in GameState.BUILDINGS:
			if b["id"] == tid:
				var lv: int = int(d["buildings"].get(tid, 0))
				var max_lv: int = int(b["max_lv"])
				inspect_body.text = "%s (Lv %d/%d)\n%s" % [b["name"], lv, max_lv, b["desc"]]
				if lv < max_lv:
					var cost: Dictionary = GameState.get_building_cost(b, lv + 1)
					var ub: Button = _mk_btn("UPGRADE LV %d (%s)" % [lv + 1, _cost_str(cost)], COL_GREEN if GameState.can_afford(cost) else COL_GHOST)
					ub.pressed.connect(func(): GameState.build_structure(tid))
					inspect_actions.add_child(ub)
				break

	elif t == "ruin":
		for r in GameState.RUINS:
			if r["id"] == tid:
				var st: Dictionary = d["ruins"].get(tid, {"status": "ruin", "garrison": 0, "pop": 0})
				if str(st.get("status", "ruin")) == "ruin":
					inspect_body.text = "Uncaptured Ruins. Rebuild into %s for +%s/t & +%d Pop!" % [r["town_name"], _cost_str(r["yield"]), int(r["pop"])]
					var rb: Button = _mk_btn("REBUILD (%s)" % _cost_str(r["cost"]), COL_GREEN if GameState.can_afford(r["cost"]) else COL_GHOST)
					rb.pressed.connect(func(): GameState.rebuild_ruin(tid))
					inspect_actions.add_child(rb)
				else:
					inspect_body.text = "%s (Active Town)\nPop: %d · Garrison: %d Soldiers\nYield: +%s/turn" % [r["town_name"], int(st.get("pop", 0)), int(st.get("garrison", 0)), _cost_str(r["yield"])]
					var gb: Button = _mk_btn("Garrison +2 Soldiers", COL_BLUE)
					gb.pressed.connect(func(): GameState.garrison_town(tid))
					inspect_actions.add_child(gb)
				break

	elif t == "lake":
		var lv: int = int(d.get("lake_palace_lv", 0))
		inspect_body.text = "Central Lake Strategic Hub (Palace Lv %d/2)\n+45 Gold, +20 Food & +35 Defense per level." % lv
		if lv < 2:
			var c_str: String = "%dG/%dS/%dT" % [180 * (lv + 1), 140 * (lv + 1), 140 * (lv + 1)]
			var lb: Button = _mk_btn(("BUILD LAKE PALACE" if lv == 0 else "UPGRADE PALACE LV 2") + " (%s)" % c_str, COL_GREEN)
			lb.pressed.connect(func(): GameState.build_lake_palace())
			inspect_actions.add_child(lb)
		var sy: Button = _mk_btn("Open Naval Shipyard", COL_BLUE)
		sy.pressed.connect(func(): build_filter = "naval"; _toggle_drawer("build"))
		inspect_actions.add_child(sy)

	elif t == "rival":
		var rv: Dictionary = GameState.get_rival(tid)
		if rv.is_empty(): return
		var st: String = str(rv["status"])
		var is_nav: bool = bool(rv["naval"])
		if st == "conquered":
			inspect_body.text = "%s — CONQUERED BY DAWNFALL!\nGarrison: %d · Producing +38 Gold & +10 Iron per turn." % [rv["name"], int(rv["garrison"])]
		else:
			inspect_body.text = "Ruler: %s | Status: %s (Rel %d)\nArmy: %d | Fort: %d%s" % [
				rv["ruler"], st.to_upper(), int(rv["rel"]), int(rv["army"]), int(rv["fort"]),
				(" | Fleet: %d (Requires Transports + Galleys)" % int(rv["fleet"])) if is_nav else " (Connected via East Pass)"
			]
			var atk_b: Button = _mk_btn("LAUNCH NAVAL INVASION" if is_nav else "MARCH & BESIEGE CITADEL", COL_CRIMSON, COL_GOLD_HI)
			atk_b.pressed.connect(func(): GameState.attack_rival(tid))
			inspect_actions.add_child(atk_b)
			var dip_b: Button = _mk_btn("Open Diplomacy & Treaties", COL_BLUE)
			dip_b.pressed.connect(func(): _toggle_drawer("diplo"))
			inspect_actions.add_child(dip_b)
