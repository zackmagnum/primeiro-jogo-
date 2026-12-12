extends Control
## Os cartões apenas mostram uma prévia. Só o rodapé equipa itens e só a
## confirmação, fora da área do rodapé, pode descontar moedas.

const CATEGORIES := ["skin", "aura", "spark"]
const ANIMATIONS := ["idle", "run", "attack"]
const MINT := UITheme.MINT
const EDGE := UITheme.LINE

@onready var preview := HeroPreview3D.new()
@onready var impact := Label.new()
var _hero: String
var _category := "skin"
var _animation := "idle"
var _selected: Dictionary
var _portrait := false
var _impact_tween: Tween


func _ready() -> void:
	UITheme.attach_animated_bg(self)
	_hero = str(SaveManager.data.get("selected_hero", "blaze_kun"))
	%CoinsBadge.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#292538"), Color("#6B5936"), 1))
	%CoinIcon.texture = UITheme.get_upgrade_icon({"id": "coin"})
	%Coins.add_theme_color_override("font_color", UITheme.BORDER_GOLD)
	%Preview.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.PANEL_BG, EDGE, 1, 18))
	%Scope.add_theme_color_override("font_color", MINT)
	%Description.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	%Receipt.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.PANEL_BG, MINT, 2, 18))
	%Balance.add_theme_color_override("font_color", UITheme.BORDER_GOLD)
	for label in [%Title, %Heading, %ItemName, %Coins]:
		UITheme.strong(label)
	UITheme.style_button(%Back)
	UITheme.style_primary(%Action)
	UITheme.style_button(%Cancel)
	UITheme.style_primary(%Buy)
	%Back.pressed.connect(_back)
	%Action.pressed.connect(_on_action)
	%Cancel.pressed.connect(_cancel_purchase)
	%Buy.pressed.connect(_equip)
	for i in CATEGORIES.size():
		%Categories.get_child(i).pressed.connect(_switch_tab.bind(CATEGORIES[i]))
		%Animations.get_child(i).pressed.connect(_set_animation.bind(ANIMATIONS[i]))

	%Stage.add_child(preview)
	preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preview.set_framing(4.6, 1.4, 0.95)
	impact.mouse_filter = Control.MOUSE_FILTER_IGNORE
	impact.add_theme_constant_override("outline_size", 6)
	%Stage.add_child(impact)
	_build_heroes()
	_switch_tab("skin")
	get_viewport().size_changed.connect(_layout)
	_layout()
	if not SaveManager.should_show_touch_controls():
		%Categories.get_child(0).grab_focus()


func _layout() -> void:
	var vp := get_viewport_rect().size
	_portrait = vp.y > vp.x
	var compact := vp.y < 650
	var side := maxi(24, roundi((vp.x - 1220.0) / 2.0))
	$Margin.add_theme_constant_override("margin_left", side)
	$Margin.add_theme_constant_override("margin_right", side)
	$Margin.add_theme_constant_override("margin_top", 8 if compact else 18)
	$Margin/RootVBox.add_theme_constant_override("separation", 8 if compact else 12)
	%Items.add_theme_constant_override("separation", 6 if compact else 8)
	%Content.vertical = _portrait
	%StageRow.vertical = not _portrait
	%Stage.custom_minimum_size = Vector2(196, 196) if _portrait else Vector2(0, 126)
	%Receipt.custom_minimum_size.x = 640 if _portrait else 520
	%CoinIcon.custom_minimum_size = Vector2.ONE * (32 if _portrait else 24)
	for line in %Info.get_children():
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if _portrait else HORIZONTAL_ALIGNMENT_CENTER
	for line in [%Title, %Heading]:
		line.add_theme_font_size_override("font_size", 42 if _portrait else 32)
	for line in [%Coins, %Description, %Scope, %Balance, %PurchaseDetail]:
		line.add_theme_font_size_override("font_size", 23 if _portrait else 16)
	%ItemName.add_theme_font_size_override("font_size", 32 if _portrait else 24)
	impact.add_theme_font_size_override("font_size", 34 if _portrait else 28)

	for button in [%Back, %Action, %Cancel, %Buy]:
		button.custom_minimum_size.y = 102 if _portrait else 64
		button.add_theme_font_size_override("font_size", 26 if _portrait else 19)
	for button in %Categories.get_children() + %Animations.get_children():
		button.custom_minimum_size.y = 86 if _portrait else 50
		button.add_theme_font_size_override("font_size", 24 if _portrait else 17)
	for button in %HeroTabs.get_children():
		button.custom_minimum_size.y = 104 if _portrait else (52 if compact else 60)
		button.get_node("Face").vertical = _portrait
		button.get_node("Face/Portrait").custom_minimum_size = Vector2.ONE * (56 if _portrait else 44)
		button.get_node("Face/Name").add_theme_font_size_override("font_size", 22 if _portrait else 18)
		var mark: TextureRect = button.get_node("State")
		var extent := 24 if _portrait else 16
		mark.offset_left = -extent - 5
		mark.offset_right = -5
		mark.offset_top = 4
		mark.offset_bottom = extent + 4
	_layout_items()


func _layout_items() -> void:
	for button in %Items.get_children():
		button.custom_minimum_size.y = 86 if _portrait else 58
		button.get_node("Row/Icon").custom_minimum_size = Vector2.ONE * (66 if _portrait else 46)
		button.get_node("Row/Name").add_theme_font_size_override("font_size", 26 if _portrait else 19)
		button.get_node("Row/Status").add_theme_font_size_override("font_size", 23 if _portrait else 16)


func _highlight(button: Button, active: bool) -> void:
	UITheme.style_button(button, MINT if active else EDGE, Color("#154851") if active else UITheme.CARD_BG)


func _build_heroes() -> void:
	for hero_id in GameData.HERO_ORDER:
		var button := Button.new()
		button.name = hero_id
		var hero: Dictionary = GameData.HEROES[hero_id]
		var available := SaveManager.is_hero_unlocked(hero_id)
		button.accessibility_name = hero.name if available else hero.name + ". " + hero.unlock_hint
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		%HeroTabs.add_child(button)
		var face := BoxContainer.new()
		face.name = "Face"
		face.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
		face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		face.alignment = BoxContainer.ALIGNMENT_CENTER
		face.add_theme_constant_override("separation", 4)
		button.add_child(face)
		var portrait := _portrait_icon(hero_id, SaveManager.get_equipped_skin(hero_id))
		portrait.name = "Portrait"
		if not available:
			portrait.modulate = Color("#A2ACBE")
		face.add_child(portrait)
		var hero_name := Label.new()
		hero_name.name = "Name"
		hero_name.text = hero["name"]
		hero_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		face.add_child(hero_name)
		var mark := TextureRect.new()
		mark.name = "State"
		mark.texture = UITheme.get_upgrade_icon({"id": "check" if available else "lock"})
		mark.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		button.add_child(mark)
		button.pressed.connect(_change_hero.bind(hero_id))


func _portrait_icon(hero_id: String, skin_id: String) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.texture = Portraits.get_portrait(hero_id, skin_id)
	return icon


func _change_hero(hero_id: String) -> void:
	_hero = hero_id
	if _category == "skin":
		_switch_tab("skin")
	else:
		_show_item(_selected)


func _equipped_id() -> String:
	if _category == "skin":
		return SaveManager.get_equipped_skin(_hero)
	return str(SaveManager.data["equipped_" + _category])


func _owned(id: String) -> bool:
	return SaveManager.is_skin_owned(_hero, id) if _category == "skin" else SaveManager.is_cosmetic_owned(id)


func _switch_tab(category: String) -> void:
	_category = category
	for i in CATEGORIES.size():
		_highlight(%Categories.get_child(i), CATEGORIES[i] == category)
	var items: Array = GameData.SKINS[_hero]
	if category == "aura":
		items = GameData.COSMETIC_AURAS
	elif category == "spark":
		items = GameData.COSMETIC_SPARKS
	for child in %Items.get_children():
		%Items.remove_child(child)
		child.queue_free()
	var selected: Dictionary = items[0]
	for item in items:
		if item["id"] == _equipped_id():
			selected = item
		_add_item(item)
	_layout_items()
	%Scroll.scroll_vertical = 0
	_animation = {"skin": "idle", "aura": "run", "spark": "attack"}[category]
	_show_item(selected)


func _add_item(item: Dictionary) -> void:
	var button := Button.new()
	button.name = item["id"]
	button.size_flags_vertical = Control.SIZE_EXPAND_FILL
	button.pressed.connect(_show_item.bind(item))
	%Items.add_child(button)
	var row := HBoxContainer.new()
	row.name = "Row"
	row.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 14
	row.offset_right = -18
	row.add_theme_constant_override("separation", 14)
	button.add_child(row)
	if _category == "skin":
		var portrait := _portrait_icon(_hero, item["id"])
		portrait.name = "Icon"
		row.add_child(portrait)
	else:
		var swatch := Control.new()
		swatch.name = "Icon"
		swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		swatch.draw.connect(_draw_effect.bind(swatch, item["color"], _category))
		row.add_child(swatch)
	var item_name := Label.new()
	item_name.name = "Name"
	UITheme.strong(item_name)
	item_name.text = item["name"]
	item_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(item_name)
	var status := Label.new()
	status.name = "Status"
	row.add_child(status)
	if item["id"] == _equipped_id():
		status.text = "Em uso"
		status.add_theme_color_override("font_color", MINT)
	elif _owned(item["id"]):
		status.text = "Na coleção"
		status.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	else:
		status.text = "%d moedas" % item["price"]
		status.add_theme_color_override("font_color", UITheme.BORDER_GOLD)
	button.accessibility_name = "%s. %s" % [item["name"], status.text]


func _draw_effect(icon: Control, color: Color, kind: String) -> void:
	var center := icon.size * 0.5
	var radius := center.x * 0.76
	if color.a < 0.01:
		icon.draw_circle(center, radius, EDGE, false, 3.0, true)
		icon.draw_line(center * 0.47, center * 1.53, EDGE, 3.0, true)
	elif kind == "aura":
		for i in 3:
			var angle := TAU * i / 3.0
			icon.draw_arc(center, radius, angle, angle + 1.64, 24, color, 3.0, true)
			icon.draw_circle(center + Vector2.from_angle(angle) * radius, radius * 0.18, color, true, -1, true)
		icon.draw_circle(center, radius * 0.42, Color(color, 0.6), true, -1, true)
	else:
		var points := PackedVector2Array()
		for i in 16:
			var length := radius * (1.0 if i % 4 == 0 else (0.7 if i % 2 == 0 else 0.32))
			points.append(center + Vector2.from_angle(TAU * i / 16.0) * length)
		icon.draw_colored_polygon(points, color)
		icon.draw_circle(center, radius * 0.22, Color.WHITE, true, -1, true)


func _show_item(item: Dictionary) -> void:
	_selected = item
	var id: String = item["id"]
	var price: int = item["price"]
	%Coins.text = "%d moedas" % SaveManager.get_coins()
	for button in %HeroTabs.get_children():
		_highlight(button, button.name == _hero)
		button.get_node("State").visible = button.name == _hero or not SaveManager.is_hero_unlocked(button.name)
	for button in %Items.get_children():
		_highlight(button, button.name == id)
		# O contorno de foco não deve ser recortado pela área de rolagem.
		button.get_theme_stylebox("focus").set_expand_margin_all(0.0)
	var hero_name: String = GameData.HEROES[_hero]["name"]
	%Scope.text = "Traje de " + hero_name if _category == "skin" else "Todos os heróis"
	%Scope.add_theme_color_override("font_color", MINT)
	if _category == "skin" and not SaveManager.is_hero_unlocked(_hero):
		%Scope.text = hero_name + " ainda bloqueado"
		%Scope.add_theme_color_override("font_color", UITheme.BORDER_GOLD)
	%ItemName.text = item["name"]
	%Description.text = str(item["desc"]).trim_suffix(" (Apenas cosmético)")
	preview.set_hero(_hero, id if _category == "skin" else SaveManager.get_equipped_skin(_hero))
	var aura := GameData.get_cosmetic_aura(id if _category == "aura" else SaveManager.data["equipped_aura"])
	preview.set_aura(aura["color"])
	_set_animation(_animation)

	%Action.disabled = false
	if id == _equipped_id():
		%Action.text = "Em uso"
		%Action.disabled = true
	elif _owned(id):
		%Action.text = "Equipar"
	elif SaveManager.get_coins() < price:
		%Action.text = "Faltam %d moedas" % (price - SaveManager.get_coins())
		%Action.disabled = true
	else:
		%Action.text = "Comprar por %d moedas" % price


func _set_animation(animation: String) -> void:
	_animation = animation
	for i in ANIMATIONS.size():
		_highlight(%Animations.get_child(i), ANIMATIONS[i] == animation)
	preview.set_anim(animation)
	if _impact_tween:
		_impact_tween.kill()
	impact.visible = animation == "attack"
	if impact.visible:
		var spark := GameData.get_cosmetic_spark(_selected["id"] if _category == "spark" else SaveManager.data["equipped_spark"])
		impact.add_theme_color_override("font_color", spark["color"])
		impact.text = str(int(GameData.HEROES[_hero]["base_damage"]))
		_impact_tween = create_tween().set_loops()
		_impact_tween.tween_method(_float_damage, 0.0, 1.0, 0.75)


func _float_damage(t: float) -> void:
	impact.position = %Stage.size * Vector2(0.67, 0.48 - 0.35 * t)
	impact.modulate.a = clampf(2.0 - 2.5 * t, 0.0, 1.0)


func _on_action() -> void:
	if %Action.disabled or $Confirm.visible:
		return
	if _owned(_selected["id"]):
		_equip()
		return
	var price: int = _selected["price"]
	var scope := "para todos os heróis"
	if _category == "skin":
		scope = "para " + str(GameData.HEROES[_hero]["name"])
	%PurchaseDetail.text = "%s %s por %d moedas." % [_selected["name"], scope, price]
	if _category == "skin" and not SaveManager.is_hero_unlocked(_hero):
		%PurchaseDetail.text += "\nO traje não libera o herói. " + str(GameData.HEROES[_hero]["unlock_hint"]) + "."
	%Balance.text = "Saldo após a compra: %d moedas" % (SaveManager.get_coins() - price)
	$Margin.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	$Margin.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	$Confirm.show()
	%Cancel.grab_focus()


func _cancel_purchase() -> void:
	$Confirm.hide()
	$Margin.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	$Margin.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	%Action.grab_focus()


func _equip() -> void:
	var id: String = _selected["id"]
	var purchased := not _owned(id)
	if id == _equipped_id() or (purchased and not $Confirm.visible):
		return
	if $Confirm.visible:
		_cancel_purchase()
	var ok: bool
	if _category == "skin":
		ok = SaveManager.buy_or_equip_skin(_hero, id)
		if ok:
			var hero_button: Button = %HeroTabs.get_node(_hero)
			hero_button.get_node("Face/Portrait").texture = Portraits.get_portrait(_hero, id)
	else:
		ok = SaveManager.buy_or_equip_cosmetic(id, _category, _selected["price"])
	if ok:
		AudioManager.play_sfx("coin" if purchased else "level_up", 0.04, -2.0)
	_switch_tab(_category)
	%Items.get_node(_equipped_id()).grab_focus()


func _back() -> void:
	if $Confirm.visible:
		_cancel_purchase()
	else:
		# Aguarde o fim do toque antes de remover a vitrine 3D da árvore.
		var target := str(RunState.get_meta("skin_return", "res://Scenes/UI/TitleScreen.tscn"))
		get_tree().change_scene_to_file.call_deferred(target)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()
