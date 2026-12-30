extends Control
## Overlay listing the cards in the Draw or Discard pile.

var _title: Label
var _list: Label

func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	var panel := ColorRect.new()
	panel.color = Color(0.04, 0.06, 0.09, 0.96)
	panel.size = Vector2(420, 560)
	panel.position = Vector2(430, 60)
	add_child(panel)

	_title = Label.new()
	_title.position = Vector2(450, 76)
	_title.add_theme_font_size_override("font_size", 20)
	add_child(_title)

	_list = Label.new()
	_list.position = Vector2(450, 112)
	_list.add_theme_font_size_override("font_size", 14)
	_list.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_list.size = Vector2(380, 480)
	add_child(_list)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		visible = false

func open(title: String, instance_ids: Array[String]) -> void:
	_title.text = title
	var names: Array[String] = []
	for instance_id in instance_ids:
		names.append(CardDefs.card_stats(CardDefs.card_by_id(instance_id), false)["name"])
	_list.text = "\n".join(names) if not names.is_empty() else "(empty)"
	visible = true
