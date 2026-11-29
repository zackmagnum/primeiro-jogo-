extends Control
## Loja de Skins e Cosméticos redesenhada com abas por categoria,
## grade visual de cards, badges de status e preview com aura ao vivo.

@onready var coins_lbl: Label = $Margin/RootVBox/Header/CoinsBadge/CoinsLbl
@onready var hero_tabs: Container = $Margin/RootVBox/HeroTabs
@onready var preview_panel: PanelContainer = $Margin/RootVBox/Content/PreviewPanel
@onready var stage_box: PanelContainer = $Margin/RootVBox/Content/PreviewPanel/VBox/StageBox
@onready var aura_preview: CPUParticles2D = $Margin/RootVBox/Content/PreviewPanel/VBox/StageBox/Stage/AuraPreview
@onready var preview_sprite: AnimatedSprite2D = $Margin/RootVBox/Content/PreviewPanel/VBox/StageBox/Stage/PreviewSprite
@onready var skin_name_lbl: Label = $Margin/RootVBox/Content/PreviewPanel/VBox/SkinNameLbl
@onready var skin_desc_lbl: Label = $Margin/RootVBox/Content/PreviewPanel/VBox/SkinDescLbl
@onready var loadout_lbl: Label = $Margin/RootVBox/Content/PreviewPanel/VBox/EquippedLoadoutLbl

@onready var anim_idle_btn: Button = $Margin/RootVBox/Content/PreviewPanel/VBox/AnimRow/AnimIdleBtn
@onready var anim_run_btn: Button = $Margin/RootVBox/Content/PreviewPanel/VBox/AnimRow/AnimRunBtn
@onready var anim_atk_btn: Button = $Margin/RootVBox/Content/PreviewPanel/VBox/AnimRow/AnimAtkBtn
@onready var action_btn: Button = $Margin/RootVBox/Content/PreviewPanel/VBox/ActionBtn

@onready var tab_skins: Button = $Margin/RootVBox/Content/ShopSide/CategoryTabs/TabSkins
@onready var tab_auras: Button = $Margin/RootVBox/Content/ShopSide/CategoryTabs/TabAuras
@onready var tab_sparks: Button = $Margin/RootVBox/Content/ShopSide/CategoryTabs/TabSparks
@onready var category_hint: Label = $Margin/RootVBox/Content/ShopSide/CategoryHint
@onready var item_grid: GridContainer = $Margin/RootVBox/Content/ShopSide/Scroll/ItemGrid
@onready var back_btn: Button = $Margin/RootVBox/Footer/BtnBack

var _hero_id: String = "blaze_kun"
var _selected_skin: String = "default"
var _active_tab: String = "skins"
var _anim_name: String = "idle"


func _ready() -> void:
	UITheme.attach_animated_bg(self)
	UITheme.bind_responsive_box($Margin/RootVBox/Content, 920.0)
	get_viewport().size_changed.connect(_update_responsive_grid)
	_update_responsive_grid()
	$Margin/RootVBox/Header/CoinsBadge.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.PANEL_BG, UITheme.BORDER_GOLD, 2, 10))
	preview_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.PANEL_BG, UITheme.BORDER_PINK, 2, 14))
	stage_box.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#120C24"), UITheme.BORDER_CYAN.darkened(0.25), 2, 12))
	UITheme.style_button(back_btn, UITheme.BORDER_PINK)

	_hero_id = str(SaveManager.data.get("selected_hero", "blaze_kun"))
	_selected_skin = SaveManager.get_equipped_skin(_hero_id)

	anim_idle_btn.pressed.connect(func(): _set_anim("idle"))
	anim_run_btn.pressed.connect(func(): _set_anim("run"))
	anim_atk_btn.pressed.connect(func(): _set_anim("attack"))
	preview_sprite.animation_finished.connect(func():
		if preview_sprite.animation == "attack":
			preview_sprite.play("attack")
	)

	tab_skins.pressed.connect(func(): _switch_tab("skins"))
	tab_auras.pressed.connect(func(): _switch_tab("auras"))
	tab_sparks.pressed.connect(func(): _switch_tab("sparks"))

	action_btn.pressed.connect(_on_skin_action)
	back_btn.pressed.connect(func():
		var ret := str(RunState.get_meta("skin_return", "res://Scenes/UI/TitleScreen.tscn"))
		get_tree().change_scene_to_file(ret)
	)

	_build_hero_tabs()
	_refresh_all()


func _set_anim(anim: String) -> void:
	_anim_name = anim
	_refresh_preview()


func _update_responsive_grid() -> void:
	if not is_instance_valid(item_grid):
		return
	var vp := get_viewport_rect().size
	item_grid.columns = 1 if vp.x < 1040.0 else 2


func _switch_tab(tab_id: String) -> void:
	_active_tab = tab_id
	_refresh_all()


func _build_hero_tabs() -> void:
	for c in hero_tabs.get_children():
		c.queue_free()
	for hid in GameData.HERO_ORDER:
		var h: Dictionary = GameData.HEROES[hid]
		var unlocked: bool = SaveManager.is_hero_unlocked(hid)
		var btn := Button.new()
		btn.text = h["name"] if unlocked else ("🔒 " + str(h["name"]))
		btn.icon = SpriteFactory.get_portrait(str(GameData.get_skin_data(hid, SaveManager.get_equipped_skin(hid))["sprite"]), 32)
		btn.expand_icon = true
		btn.custom_minimum_size = Vector2(205, 44)
		var active: bool = (hid == _hero_id)
		UITheme.style_button(btn, Color(h["color"]) if active else UITheme.BORDER_CYAN, Color("#3A2870") if active else UITheme.CARD_BG)
		btn.pressed.connect(func():
			_hero_id = hid
			_selected_skin = SaveManager.get_equipped_skin(hid)
			_build_hero_tabs()
			_refresh_all()
		)
		hero_tabs.add_child(btn)


func _refresh_all() -> void:
	coins_lbl.text = "Moedas Anime: %d" % SaveManager.get_coins()
	_style_category_tabs()
	_refresh_preview()
	_rebuild_grid()


func _style_category_tabs() -> void:
	UITheme.style_button(tab_skins, UITheme.BORDER_CYAN, Color("#3A2870") if _active_tab == "skins" else UITheme.CARD_BG)
	UITheme.style_button(tab_auras, UITheme.BORDER_PINK, Color("#3A2870") if _active_tab == "auras" else UITheme.CARD_BG)
	UITheme.style_button(tab_sparks, UITheme.BORDER_GOLD, Color("#3A2870") if _active_tab == "sparks" else UITheme.CARD_BG)

	UITheme.style_button(anim_idle_btn, UITheme.BORDER_CYAN, Color("#3A2870") if _anim_name == "idle" else UITheme.CARD_BG)
	UITheme.style_button(anim_run_btn, UITheme.BORDER_CYAN, Color("#3A2870") if _anim_name == "run" else UITheme.CARD_BG)
	UITheme.style_button(anim_atk_btn, UITheme.BORDER_CYAN, Color("#3A2870") if _anim_name == "attack" else UITheme.CARD_BG)


func _refresh_preview() -> void:
	var skin := GameData.get_skin_data(_hero_id, _selected_skin)
	var spr_path := str(skin["sprite"])
	var fsize := SpriteFactory.get_detected_frame_size(spr_path, 32, 4)
	preview_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview_sprite.sprite_frames = SpriteFactory.get_character_frames(spr_path, fsize)
	var sc := 4.6 * (32.0 / float(fsize)) * 1.06
	preview_sprite.scale = Vector2(sc, sc)
	preview_sprite.play(_anim_name)

	var eq_aura := GameData.get_cosmetic_aura(str(SaveManager.data.get("equipped_aura", "aura_none")))
	var eq_spark := GameData.get_cosmetic_spark(str(SaveManager.data.get("equipped_spark", "spark_default")))
	var aura_col: Color = eq_aura["color"]
	if aura_col.a <= 0.01:
		aura_preview.emitting = false
	else:
		aura_preview.color = aura_col
		aura_preview.emitting = true

	skin_name_lbl.text = "%s — %s" % [GameData.HEROES[_hero_id]["name"], skin["name"]]
	skin_desc_lbl.text = str(skin["desc"])
	loadout_lbl.text = "Aura: %s  •  Impacto: %s\n(100%% Cosmético • Sem bônus em combate)" % [eq_aura["name"], eq_spark["name"]]

	var owned: bool = SaveManager.is_skin_owned(_hero_id, _selected_skin)
	var equipped: bool = (SaveManager.get_equipped_skin(_hero_id) == _selected_skin)
	var price := int(skin.get("price", 0))

	if equipped:
		action_btn.text = "✔ Skin Equipada"
		action_btn.disabled = true
		UITheme.style_button(action_btn, Color("#69F0AE"))
	elif owned:
		action_btn.text = "Equipar Esta Skin"
		action_btn.disabled = false
		UITheme.style_button(action_btn, UITheme.BORDER_CYAN, Color("#243B6B"))
	else:
		var can_buy: bool = SaveManager.get_coins() >= price
		action_btn.text = "Comprar Skin • %d Moedas" % price
		action_btn.disabled = not can_buy
		UITheme.style_button(action_btn, UITheme.BORDER_GOLD if can_buy else Color("#777777"), Color("#4A2B18") if can_buy else UITheme.CARD_LOCKED)


func _rebuild_grid() -> void:
	for c in item_grid.get_children():
		c.queue_free()

	match _active_tab:
		"skins":
			category_hint.text = "Skins mudam a aparência do personagem escolhido. Clique para visualizar ou equipar."
			for s in GameData.SKINS.get(_hero_id, []):
				_add_skin_card(s)
		"auras":
			category_hint.text = "Auras de corrida liberam partículas exclusivas no seu herói durante a batalha."
			for a in GameData.COSMETIC_AURAS:
				_add_cosmetic_card(a, "aura")
		"sparks":
			category_hint.text = "Efeitos de impacto personalizam a cor dos números e brilhos ao acertar monstros."
			for sp in GameData.COSMETIC_SPARKS:
				_add_cosmetic_card(sp, "spark")


func _add_skin_card(skin: Dictionary) -> void:
	var sid: String = str(skin["id"])
	var owned: bool = SaveManager.is_skin_owned(_hero_id, sid)
	var equipped: bool = (SaveManager.get_equipped_skin(_hero_id) == sid)
	var selected: bool = (_selected_skin == sid)
	var price := int(skin.get("price", 0))

	var border := UITheme.BORDER_GOLD if selected else (Color("#69F0AE") if equipped else UITheme.BORDER_CYAN)
	var fill := Color("#332563") if selected else UITheme.CARD_BG
	var card := _create_shop_card_base(border, fill)

	var vb: VBoxContainer = card.get_child(0)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	vb.add_child(top)

	var thumb := _make_icon_box(border, SpriteFactory.get_portrait(str(skin["sprite"]), 32), Color.TRANSPARENT)
	top.add_child(thumb)

	var meta := VBoxContainer.new()
	meta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta.add_theme_constant_override("separation", 4)
	top.add_child(meta)

	var badge_txt := "EQUIPADA ✔" if equipped else ("ADQUIRIDA" if owned else ("%d MOEDAS" % price))
	var badge_col := Color("#69F0AE") if equipped else (UITheme.BORDER_CYAN if owned else UITheme.BORDER_GOLD)
	meta.add_child(UITheme.make_pill_badge(badge_txt, badge_col))

	var nm := Label.new()
	nm.text = str(skin["name"])
	nm.add_theme_font_size_override("font_size", 16)
	meta.add_child(nm)

	var desc := Label.new()
	desc.text = str(skin["desc"])
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	desc.add_theme_font_size_override("font_size", 12)
	vb.add_child(desc)

	var btn := Button.new()
	if equipped:
		btn.text = "Visualizando (Equipada)" if selected else "Visualizar"
	elif owned:
		btn.text = "Equipar" if selected else "Visualizar / Equipar"
	else:
		btn.text = "Visualizar (%d Moedas)" % price
	UITheme.style_button(btn, border)
	btn.pressed.connect(func():
		if selected and owned and not equipped:
			SaveManager.buy_or_equip_skin(_hero_id, sid)
			AudioManager.play_sfx("level_up", 0.05, -2.0)
		_selected_skin = sid
		_refresh_all()
	)
	vb.add_child(btn)


func _add_cosmetic_card(item: Dictionary, category: String) -> void:
	var cid: String = str(item["id"])
	var owned: bool = SaveManager.is_cosmetic_owned(cid)
	var eq_key := "equipped_aura" if category == "aura" else "equipped_spark"
	var equipped: bool = (str(SaveManager.data.get(eq_key, "")) == cid)
	var price := int(item.get("price", 0))
	var col: Color = item.get("color", UITheme.BORDER_PINK)
	if col.a <= 0.05:
		col = UITheme.BORDER_CYAN

	var border := Color("#69F0AE") if equipped else col
	var card := _create_shop_card_base(border, Color("#2C2456") if equipped else UITheme.CARD_BG)
	var vb: VBoxContainer = card.get_child(0)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	vb.add_child(top)

	var preview_tex: Texture2D = SpriteFactory.get_pickup_texture(1 if category == "aura" else 2)
	top.add_child(_make_icon_box(border, preview_tex, col))

	var meta := VBoxContainer.new()
	meta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta.add_theme_constant_override("separation", 4)
	top.add_child(meta)

	var badge_txt := "EQUIPADO ✔" if equipped else ("ADQUIRIDO" if owned else ("%d MOEDAS" % price))
	var badge_col := Color("#69F0AE") if equipped else (UITheme.BORDER_CYAN if owned else UITheme.BORDER_GOLD)
	meta.add_child(UITheme.make_pill_badge(badge_txt, badge_col))

	var nm := Label.new()
	nm.text = str(item["name"])
	nm.add_theme_font_size_override("font_size", 16)
	meta.add_child(nm)

	var desc := Label.new()
	desc.text = str(item["desc"])
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	desc.add_theme_font_size_override("font_size", 12)
	vb.add_child(desc)

	var btn := Button.new()
	var can_buy: bool = SaveManager.get_coins() >= price
	if equipped:
		btn.text = "✔ Equipado"
		btn.disabled = true
	elif owned:
		btn.text = "Equipar Cosmético"
	else:
		btn.text = "Comprar • %d Moedas" % price
		btn.disabled = not can_buy
	UITheme.style_button(btn, border)
	btn.pressed.connect(func():
		if SaveManager.buy_or_equip_cosmetic(cid, category, price):
			AudioManager.play_sfx("coin", 0.04, 0.0)
			_refresh_all()
	)
	vb.add_child(btn)


func _create_shop_card_base(border: Color, fill: Color) -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(360, 175)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(fill, border, 2, 12))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	card.add_child(vb)
	item_grid.add_child(card)
	return card


func _make_icon_box(border: Color, tex: Texture2D, tint: Color) -> PanelContainer:
	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(56, 56)
	box.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#150F2B"), border, 2, 10))
	var icon := TextureRect.new()
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.texture = tex
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if tint.a > 0.05:
		icon.modulate = tint
	box.add_child(icon)
	return box


func _on_skin_action() -> void:
	if SaveManager.buy_or_equip_skin(_hero_id, _selected_skin):
		AudioManager.play_sfx("level_up", 0.05, -2.0)
		_build_hero_tabs()
		_refresh_all()
