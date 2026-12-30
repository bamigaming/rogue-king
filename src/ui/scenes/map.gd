extends Control
## The run map: 3 lanes x 8 floors plus the boss, drawn bottom-up. Reachable
## nodes glow and are clickable; visited nodes are dimmed.

const NODE_RADIUS := 22.0
const LANE_SPACING := 200.0
const ROW_SPACING := 62.0
const ORIGIN := Vector2(340, 660)

var run: RunState
var reachable_ids := {}
var hover_id := ""

func _ready() -> void:
	run = RunStore.run
	if run == null:
		RunStore.navigate()
		return
	for node in Run.reachable_nodes(run):
		reachable_ids[node.id] = true
	_draw_header()
	add_child(UIKit.make_menu_button(func() -> void: RunStore.go_to_menu(), Vector2(1120, 66)))

func _node_pos(node: MapNode) -> Vector2:
	return ORIGIN + Vector2(node.column * LANE_SPACING, -node.row * ROW_SPACING)

func _draw_header() -> void:
	var king_hp := Label.new()
	king_hp.text = "Black King HP: %d" % run.king_hp
	king_hp.position = Vector2(24, 16)
	king_hp.add_theme_font_size_override("font_size", 18)
	king_hp.add_theme_color_override("font_color", Color(1, 0.6, 0.6))
	add_child(king_hp)

	var info := Label.new()
	info.text = "Deck %d | Battles won %d | Seed %d" % [run.deck.size(), run.battles_won, run.seed_value]
	info.position = Vector2(24, 44)
	info.add_theme_font_size_override("font_size", 14)
	info.add_theme_color_override("font_color", Color(0.75, 0.78, 0.84))
	add_child(info)

	var legend := Label.new()
	legend.text = "N = Fight   E = Elite   R = Rest   T = Treasure   B = Boss\nClick a glowing node to travel."
	legend.position = Vector2(900, 16)
	legend.add_theme_font_size_override("font_size", 14)
	legend.add_theme_color_override("font_color", Color(0.75, 0.78, 0.84))
	add_child(legend)

func _draw() -> void:
	if run == null:
		return
	var font := ThemeDB.fallback_font
	# Edges first, then nodes on top.
	for edge in run.map.edges:
		var from := _node_pos(run.map.node_by_id(edge.from_id))
		var to := _node_pos(run.map.node_by_id(edge.to_id))
		draw_line(from, to, Color(1, 1, 1, 0.18), 2.0)
	for row in run.map.rows:
		for node in row:
			var pos := _node_pos(node)
			var is_reachable: bool = reachable_ids.has(node.id)
			var is_visited: bool = run.visited.has(node.id)
			var colour := Color(0.35, 0.4, 0.48)
			if is_reachable:
				colour = Color(0.35, 0.85, 0.6)
			elif is_visited:
				colour = Color(0.55, 0.5, 0.3)
			if node.id == hover_id and is_reachable:
				colour = colour.lightened(0.35)
			draw_circle(pos, NODE_RADIUS, Color(colour.r, colour.g, colour.b, 0.25 if not is_reachable else 0.5))
			draw_arc(pos, NODE_RADIUS, 0.0, TAU, 32, colour, 2.0)
			var glyph := _node_glyph(node.type)
			draw_string(font, pos + Vector2(-7, 7), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, colour.lightened(0.4))

func _node_glyph(type: int) -> String:
	match type:
		Types.NodeType.ELITE:
			return "E"
		Types.NodeType.REST:
			return "R"
		Types.NodeType.TREASURE:
			return "T"
		Types.NodeType.BOSS:
			return "B"
	return "N"

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var new_hover := ""
		for node in Run.reachable_nodes(run):
			if event.position.distance_to(_node_pos(node)) <= NODE_RADIUS:
				new_hover = node.id
				break
		if new_hover != hover_id:
			hover_id = new_hover
			queue_redraw()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for node in Run.reachable_nodes(run):
			if event.position.distance_to(_node_pos(node)) <= NODE_RADIUS:
				var next_run := Run.enter_node(run, node.id)
				RunStore.set_run(next_run)
				RunStore.navigate()
				return
