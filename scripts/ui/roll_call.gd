class_name RollCall
extends CanvasLayer
## Bilan de campagne de la cinématique de sortie : les opérateurs de
## l'équipe (`OperatorRoster`) défilent l'un après l'autre en fondu,
## portrait à gauche ; indicatif, nom, missions jouées et réussies,
## meilleure appréciation.

## Durée d'une fiche (s) et de ses fondus.
const CARD_TIME := 2.6
const FADE := 0.45
const FACE_SIZE := 176

## Début du défilé (s, temps de la cinématique).
var start: float = 0.0
var _cards: Array[Control] = []


func _init(at: float = 0.0) -> void:
	start = at
	name = "RollCall"
	# Sous le calque de la cinématique : ses bandes et son fondu au noir
	# passent devant.
	layer = 89


func _ready() -> void:
	var roster := OperatorRoster.current()
	for i in roster.operators.size():
		_cards.append(_card(roster.operators[i], i))
	update(0.0)


## Fin du défilé (s).
func end() -> float:
	return start + CARD_TIME * _cards.size()


## Opacité des fiches à l'instant `t` de la cinématique.
func update(t: float) -> void:
	for i in _cards.size():
		var from := start + CARD_TIME * i
		var shown := smoothstep(from, from + FADE, t) * (1.0 - smoothstep(from + CARD_TIME - FADE, from + CARD_TIME, t))
		_cards[i].modulate.a = shown
		_cards[i].visible = shown > 0.001


func _card(profile: OperatorProfile, index: int) -> Control:
	var card := HBoxContainer.new()
	card.name = "Card%d" % (index + 1)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.anchor_left = 0.2
	card.anchor_right = 0.8
	card.anchor_top = 0.3
	card.anchor_bottom = 0.7
	card.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_theme_constant_override(&"separation", 28)
	add_child(card)
	var frame := PanelContainer.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.05, 0.06, 0.6)
	style.border_color = Color(0.95, 0.78, 0.45, 0.8)
	style.set_border_width_all(2)
	style.set_content_margin_all(3)
	frame.add_theme_stylebox_override(&"panel", style)
	card.add_child(frame)
	# Portrait à visage découvert : sans JVN ni cagoule, le reste de la tenue
	# choisie.
	var look := profile.duplicate() as OperatorProfile
	look.nvg = false
	look.balaclava = false
	var face := FacePortrait.build(self, FACE_SIZE, look, "Face%d" % (index + 1), 0.55, 0.6)
	var picture := TextureRect.new()
	picture.texture = face["texture"]
	picture.custom_minimum_size = Vector2(FACE_SIZE, FACE_SIZE)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(picture)
	var rows := VBoxContainer.new()
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rows.add_theme_constant_override(&"separation", 4)
	card.add_child(rows)
	rows.add_child(_line(profile.callsign.to_upper(), 22, Color(0.95, 0.78, 0.45)))
	rows.add_child(_line(profile.name, 46, Color(0.95, 0.95, 0.92)))
	rows.add_child(_line(profile.campaign_text(), 22, Color(0.85, 0.85, 0.82)))
	if profile.best_grade >= 0:
		rows.add_child(_line("Meilleure appréciation : %s" % MissionReport.GRADE_NAMES[profile.best_grade], 22, Color(0.85, 0.85, 0.82)))
	return card


func _line(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	label.add_theme_constant_override(&"outline_size", 6)
	return label
