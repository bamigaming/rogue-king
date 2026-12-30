class_name TutorialOverlay
extends Control
## First-battle tutorial overlay. Shown once per installation; the flag lives
## in user:// next to the save file.

const FLAG_PATH := "user://tutorial_seen.flag"

static func has_seen_tutorial() -> bool:
	return FileAccess.file_exists(FLAG_PATH)

static func mark_tutorial_seen() -> void:
	var file := FileAccess.open(FLAG_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string("1")
		file.close()

func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	var panel := ColorRect.new()
	panel.color = Color(0.03, 0.05, 0.08, 0.94)
	panel.size = Vector2(720, 480)
	panel.position = Vector2(280, 100)
	add_child(panel)

	var title := Label.new()
	title.text = "How to play"
	title.position = Vector2(320, 124)
	title.add_theme_font_size_override("font_size", 28)
	add_child(title)

	var body := Label.new()
	body.text = """You command the BLACK KING. Survive the White army.

Every turn has three phases:
  1. INTENT - the White pieces lock in their attacks (red tiles).
  2. CHAOS - you get 3 Authority and draw 5 cards.
     Click a card, then click a glowing tile to play it.
  3. RESOLUTION - the locked attacks fire, one by one.

Rules that matter:
  - Sliding pieces (Rook/Bishop/Queen) charge in a straight line.
    Put anything in their path and they crash: the blocker takes
    the hit, the slider takes 1 recoil damage, and everything
    behind the blocker is safe.
  - The Abyss (dark tiles) blocks sliders. Knights jump over it.
    Anything pushed into it drowns instantly.
  - Summoned allies strike on their own during the resolution.
  - If the Black King falls, the run ends.

Hover a target with a card selected to preview the whole turn."""
	body.position = Vector2(320, 176)
	body.add_theme_font_size_override("font_size", 15)
	body.size = Vector2(640, 340)
	add_child(body)

	var button := Button.new()
	button.text = "Got it"
	button.position = Vector2(580, 510)
	button.size = Vector2(140, 44)
	button.pressed.connect(func() -> void:
		mark_tutorial_seen()
		visible = false)
	add_child(button)
