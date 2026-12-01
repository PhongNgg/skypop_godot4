extends Control

const IC_BGM_ON: Texture2D = preload("res://assets/ui/ic_bgm_on.svg")
const IC_BGM_OFF: Texture2D = preload("res://assets/ui/ic_bgm_off.svg")
const IC_SND_ON: Texture2D = preload("res://assets/ui/ic_sound_on.svg")
const IC_SND_OFF: Texture2D = preload("res://assets/ui/ic_sound_off.svg")
const IC_QUEST: Texture2D = preload("res://assets/ui/ic_quest.svg")
const IC_SHOP: Texture2D = preload("res://assets/ui/ic_shop.svg")

@onready var top_hud: Control = $TopHud
@onready var mode_cards: Control = $ModeCards
@onready var coins_label: Label = $TopHud/CoinsLabel
@onready var btn_bgm: Button = $TopHud/BtnBgm
@onready var btn_sound: Button = $TopHud/BtnSound
@onready var btn_quest: Button = $TopHud/BtnQuest
@onready var btn_shop: Button = $TopHud/BtnShop
@onready var title_label: Label = $HeroTitle
@onready var btn_classic: Button = $ModeCards/BtnClassic
@onready var btn_timed: Button = $ModeCards/BtnTimed
@onready var btn_boss: Button = $ModeCards/BtnBoss
@onready var btn_blitz: Button = $ModeCards/BtnBlitz
@onready var popup_host: CanvasLayer = $PopupHost

func _ready() -> void:
	AdManager.show_banner()
	EventBus.banner_height_changed.connect(_adjust_for_banner)
	EventBus.coins_updated.connect(func(_c: int) -> void: _refresh_ui())
	EventBus.settings_changed.connect(_refresh_ui)
	get_viewport().size_changed.connect(_apply_adaptive_layout)
	_apply_adaptive_layout()
	_apply_theme()
	_refresh_ui()
	_play_entrance_animations()

func _play_entrance_animations() -> void:
	title_label.pivot_offset = title_label.size * 0.5
	var tw_title: Tween = create_tween().set_loops()
	tw_title.tween_property(title_label, "position:y", title_label.position.y - 8.0, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw_title.tween_property(title_label, "position:y", title_label.position.y, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	var cards: Array[Button] = [btn_classic, btn_timed, btn_boss, btn_blitz]
	for i: int in range(cards.size()):
		var c: Button = cards[i]
		c.modulate.a = 0.0
		var tw: Tween = create_tween()
		tw.tween_property(c, "modulate:a", 1.0, 0.28).set_delay(float(i) * 0.07).set_trans(Tween.TRANS_SINE)

func _apply_theme() -> void:
	UiTheme.style_label(coins_label, Color("#FEF08A"))
	UiTheme.style_label(title_label, Color("#FFFFFF"))
	UiTheme.style_button(btn_quest, Color("#7C3AED"), Color("#C4B5FD"), 18)
	UiTheme.style_button(btn_shop, Color("#D97706"), Color("#FDE047"), 18)
	btn_quest.icon = IC_QUEST
	btn_quest.expand_icon = true
	btn_shop.icon = IC_SHOP
	btn_shop.expand_icon = true
	btn_bgm.expand_icon = true
	btn_sound.expand_icon = true
	UiTheme.style_button(btn_classic, Color("#0284C7"), Color("#7DD3FC"), 28)
	UiTheme.style_button(btn_timed, Color("#0D9488"), Color("#5EEAD4"), 28)
	UiTheme.style_button(btn_boss, Color("#DB2777"), Color("#F9A8D4"), 28)
	UiTheme.style_button(btn_blitz, Color("#EA580C"), Color("#FDBA74"), 28)

func _adjust_for_banner(_banner_h: int) -> void:
	_apply_adaptive_layout()

func _apply_adaptive_layout() -> void:
	var layout := ViewportAdapter.compute(
		get_viewport_rect().size,
		DisplayServer.get_display_safe_area(),
		DisplayServer.window_get_size(),
		AdManager.get_banner_safe_height()
	)
	top_hud.offset_top = layout.safe_top
	top_hud.offset_bottom = layout.safe_top + 86.0
	top_hud.offset_left = layout.content_margin_x * 0.5
	top_hud.offset_right = -layout.content_margin_x * 0.5
	mode_cards.offset_left = layout.content_margin_x
	mode_cards.offset_right = -layout.content_margin_x
	mode_cards.offset_bottom = -(layout.safe_bottom + float(AdManager.get_banner_safe_height()) + 32.0)

func _refresh_ui() -> void:
	coins_label.text = tr("UI_COINS") % int(SaveManager.data.get("coins", 0))
	btn_quest.text = tr("UI_QUESTS_READY") if SaveManager.has_claimable_quest() else tr("UI_QUESTS")
	btn_shop.text = tr("UI_SHOP")
	title_label.text = tr("APP_TITLE")

	var bgm_on: bool = SaveManager.is_bgm_enabled()
	var snd_on: bool = SaveManager.is_sound_enabled()
	btn_bgm.text = ""
	btn_sound.text = ""
	btn_bgm.icon = IC_BGM_ON if bgm_on else IC_BGM_OFF
	btn_sound.icon = IC_SND_ON if snd_on else IC_SND_OFF
	UiTheme.style_button(btn_bgm, Color("#0369A1") if bgm_on else Color("#475569"), Color("#7DD3FC") if bgm_on else Color("#94A3B8"), 18)
	UiTheme.style_button(btn_sound, Color("#059669") if snd_on else Color("#DC2626"), Color("#6EE7B7") if snd_on else Color("#FCA5A5"), 18)

	var lv: int = int(SaveManager.data.get("unlocked_level", 1))
	var t_lv: int = int(SaveManager.data.get("timed_best_stage", 1))
	var b_lv: int = int(SaveManager.data.get("boss_best_stage", 1))
	var blitz_best: int = int(SaveManager.data.get("blitz_high_score", 0))
	btn_classic.text = tr("HUB_CLASSIC") % lv
	btn_timed.text = tr("HUB_TIMED") % t_lv
	btn_boss.text = tr("HUB_BOSS") % b_lv
	btn_blitz.text = tr("HUB_BLITZ") % blitz_best

func _on_bgm_pressed() -> void:
	SaveManager.toggle_bgm()
	EventBus.sfx_requested.emit("ui_click", 1.0)

func _on_sound_pressed() -> void:
	SaveManager.toggle_all_sound()
	EventBus.sfx_requested.emit("ui_click", 1.0)

func _on_classic_pressed() -> void:
	EventBus.sfx_requested.emit("ui_click", 1.0)
	GameManager.go_to_level_map()

func _on_timed_pressed() -> void:
	EventBus.sfx_requested.emit("ui_click", 1.0)
	GameManager.start_timed_mode(int(SaveManager.data.get("timed_best_stage", 1)))

func _on_boss_pressed() -> void:
	EventBus.sfx_requested.emit("ui_click", 1.0)
	GameManager.start_boss_mode(int(SaveManager.data.get("boss_best_stage", 1)))

func _on_blitz_pressed() -> void:
	EventBus.sfx_requested.emit("ui_click", 1.0)
	GameManager.start_blitz_mode()

func _on_quest_pressed() -> void:
	EventBus.sfx_requested.emit("ui_click", 1.0)
	_open_daily_quests_popup()

func _on_shop_pressed() -> void:
	EventBus.sfx_requested.emit("ui_click", 1.0)
	_open_shop_popup()

func _open_daily_quests_popup() -> void:
	AdManager.hide_banner()
	var panel := PanelContainer.new()
	UiTheme.style_panel(panel)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(840, 620)
	panel.offset_left = -420
	panel.offset_top = -310
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 20)
	panel.add_child(vb)

	var title := Label.new()
	title.text = tr("QUEST_TITLE")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	UiTheme.style_label(title, Color("#FEF08A"))
	vb.add_child(title)

	for q in SaveManager.data["daily_quests"].get("quests", []):
		var row := HBoxContainer.new()
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 26)
		var q_title: String = tr(str(q.get("title_key", q.get("title", ""))))
		lbl.text = "%s (%d/%d)" % [q_title, int(q["progress"]), int(q["target"])]
		UiTheme.style_label(lbl)
		row.add_child(lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(200, 68)
		btn.add_theme_font_size_override("font_size", 24)
		var qid := str(q["id"])
		if bool(q["claimed"]):
			btn.text = tr("QUEST_CLAIMED")
			btn.disabled = true
			UiTheme.style_button(btn, Color("#334155"), Color("#475569"), 16)
		elif int(q["progress"]) >= int(q["target"]):
			btn.text = tr("QUEST_CLAIM") % int(q["reward_coins"])
			UiTheme.style_button(btn, Color("#059669"), Color("#6EE7B7"), 16)
			btn.pressed.connect(func():
				if SaveManager.claim_quest(qid):
					EventBus.sfx_requested.emit("coin", 1.0)
					btn.text = tr("QUEST_CLAIMED")
					btn.disabled = true
					_refresh_ui()
			)
		else:
			btn.text = tr("QUEST_IN_PROGRESS")
			btn.disabled = true
			UiTheme.style_button(btn, Color("#334155"), Color("#475569"), 16)
		row.add_child(btn)
		vb.add_child(row)

	var close_btn := Button.new()
	close_btn.custom_minimum_size = Vector2(0, 80)
	close_btn.add_theme_font_size_override("font_size", 30)
	close_btn.text = tr("UI_CLOSE")
	UiTheme.style_button(close_btn, Color("#0284C7"), Color("#7DD3FC"), 20)
	close_btn.pressed.connect(func():
		panel.queue_free()
		AdManager.show_banner()
	)
	vb.add_child(close_btn)
	popup_host.add_child(panel)

func _open_shop_popup() -> void:
	AdManager.hide_banner()
	var panel := PanelContainer.new()
	UiTheme.style_panel(panel)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(840, 680)
	panel.offset_left = -420
	panel.offset_top = -340
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	panel.add_child(vb)

	var title := Label.new()
	title.text = tr("SHOP_TITLE")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	UiTheme.style_label(title, Color("#FEF08A"))
	vb.add_child(title)

	var catalog: Array[PowerUpConfig] = GameManager.get_shop_powerups()
	for cfg: PowerUpConfig in catalog:
		var row := HBoxContainer.new()
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 26)
		lbl.text = tr(cfg.shop_desc_key) % SaveManager.get_item_count(cfg.id)
		UiTheme.style_label(lbl)
		row.add_child(lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(210, 66)
		btn.add_theme_font_size_override("font_size", 24)
		btn.text = tr("SHOP_BUY") % cfg.coin_cost
		UiTheme.style_button(btn, Color("#D97706"), Color("#FDE047"), 16)
		btn.pressed.connect(func() -> void:
			if SaveManager.spend_coins(cfg.coin_cost):
				SaveManager.add_item(cfg.id, 1)
				EventBus.sfx_requested.emit("coin", 1.0)
				lbl.text = tr(cfg.shop_desc_key) % SaveManager.get_item_count(cfg.id)
				_refresh_ui()
		)
		row.add_child(btn)
		vb.add_child(row)

	var btn_ad := Button.new()
	btn_ad.custom_minimum_size = Vector2(0, 78)
	btn_ad.add_theme_font_size_override("font_size", 28)
	btn_ad.text = tr("SHOP_FREE_AD")
	UiTheme.style_button(btn_ad, Color("#DB2777"), Color("#F9A8D4"), 20)
	btn_ad.pressed.connect(func():
		AdManager.show_rewarded("shop_free_coins", func():
			SaveManager.add_coins(60)
			EventBus.sfx_requested.emit("coin", 1.0)
			_refresh_ui()
		)
	)
	vb.add_child(btn_ad)

	var close_btn := Button.new()
	close_btn.custom_minimum_size = Vector2(0, 80)
	close_btn.add_theme_font_size_override("font_size", 30)
	close_btn.text = tr("UI_CLOSE")
	UiTheme.style_button(close_btn, Color("#0284C7"), Color("#7DD3FC"), 20)
	close_btn.pressed.connect(func():
		panel.queue_free()
		AdManager.show_banner()
	)
	vb.add_child(close_btn)
	popup_host.add_child(panel)
