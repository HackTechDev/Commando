class_name Dropdown
extends Button
## Liste déroulante du jeu, à la place d'`OptionButton` : mêmes appels
## (`add_item`, `select`, `selected`, `item_count`, `get_item_id`,
## `get_item_text`, `clear`, signal `item_selected`), mais la liste s'ouvre
## dans un `OverlayPanel` au lieu d'une fenêtre surgissante (qui fait écrire
## des erreurs « disconnect … focus_entered » au jeu exporté).

## Élément choisi à la souris ou au clavier (pas par `select`) ; seulement
## s'il change, comme `OptionButton`.
signal item_selected(index: int)

## Hauteur maximale de la liste ouverte (px) ; au-delà, elle défile.
const LIST_HEIGHT := 420.0

## Élément affiché (-1 : aucun).
var selected: int:
	get:
		return _selected
	set(value):
		select(value)
var item_count: int:
	get:
		return _items.size()

var _items: Array[Dictionary] = []
var _selected: int = -1
var _list: OverlayPanel


func _init() -> void:
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	clip_text = true
	pressed.connect(_open)


## Ajoute un élément ; `id` -1 : son rang. Le premier est choisi d'office.
func add_item(label: String, id: int = -1) -> void:
	_items.append({"text": label, "id": _items.size() if id == -1 else id})
	if _items.size() == 1:
		select(0)


func clear() -> void:
	_items.clear()
	select(-1)


func select(index: int) -> void:
	_selected = index if index >= 0 and index < _items.size() else -1
	text = get_item_text(_selected) if _selected >= 0 else ""
	queue_redraw()


func get_item_text(index: int) -> String:
	return _items[index]["text"]


func get_item_id(index: int) -> int:
	return _items[index]["id"]


func get_selected_id() -> int:
	return get_item_id(selected) if selected >= 0 else -1


func set_item_text(index: int, label: String) -> void:
	_items[index]["text"] = label
	if index == selected:
		text = label


## Vrai pendant que la liste est ouverte.
func is_open() -> bool:
	return is_instance_valid(_list)


func _draw() -> void:
	# Flèche à droite, celle des listes de Godot.
	var arrow := get_theme_icon(&"arrow", &"OptionButton")
	if arrow:
		var at := Vector2(size.x - arrow.get_width() - 6.0, (size.y - arrow.get_height()) * 0.5)
		draw_texture(arrow, at, get_theme_color(&"font_color"))


func _get_minimum_size() -> Vector2:
	var arrow := get_theme_icon(&"arrow", &"OptionButton")
	return Vector2(arrow.get_width() + 12.0 if arrow else 0.0, 0.0)


func _open() -> void:
	if is_open() or _items.is_empty():
		return
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var rows := VBoxContainer.new()
	rows.name = "Items"
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override(&"separation", 0)
	scroll.add_child(rows)
	var current: Button = null
	for i in _items.size():
		var item := Button.new()
		item.name = "Item%d" % i
		item.text = get_item_text(i)
		item.flat = true
		item.alignment = HORIZONTAL_ALIGNMENT_LEFT
		item.toggle_mode = true
		item.button_pressed = i == selected
		item.pressed.connect(_choose.bind(i))
		rows.add_child(item)
		if i == selected:
			current = item
	var height := rows.get_combined_minimum_size().y
	scroll.custom_minimum_size.y = minf(height, LIST_HEIGHT)
	_list = OverlayPanel.open(self, scroll)
	_list.closed.connect(func() -> void: _list = null)
	if current:
		current.grab_focus.call_deferred()
		scroll.ensure_control_visible.call_deferred(current)


func _choose(index: int) -> void:
	if is_open():
		_list.close()
	grab_focus()
	if index == selected:
		return
	select(index)
	item_selected.emit(index)
