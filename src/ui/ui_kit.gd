class_name UIKit
## Small shared UI factories so every screen builds identical controls.

## The standard "Menu" button that leaves for the title screen. The run stays
## saved, so Continue keeps working from the menu. Screens that have free space
## in their top-right corner use the default position; the battle scene passes
## its own coordinates inside the HUD column.
static func make_menu_button(on_pressed: Callable, pos := Vector2(1120, 16), button_size := Vector2(140, 36)) -> Button:
	var button := Button.new()
	button.text = "Menu"
	button.position = pos
	button.size = button_size
	button.pressed.connect(on_pressed)
	return button