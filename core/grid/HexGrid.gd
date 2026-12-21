class_name HexGrid
extends Node2D

# Flat-top hex board. Cells use AXIAL coordinates: Vector2i(q, r).
# Encounters are written in (column, row) and converted with offset_to_axial().
# Draws itself with plain shapes, so no TileSet or art is needed yet.

signal cell_clicked(cell: Vector2i)

const DIRECTIONS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1),
	Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1),
]

@export var hex_size: float = 40.0   # centre to corner, in pixels
@export var floor_color: Color = Color(0.82, 0.84, 0.80)
@export var wall_color: Color = Color(0.25, 0.27, 0.30)
@export var line_color: Color = Color(0.15, 0.15, 0.18)

var cells: Dictionary = {}       # { Vector2i: true }  every hex on the board
var walls: Dictionary = {}       # { Vector2i: true }  block movement and line of sight
var occupants: Dictionary = {}   # { Vector2i: BaseCharacter }
var highlights: Dictionary = {}  # { Vector2i: Color }


# BUILDING THE BOARD

func build(width: int, height: int, wall_offsets: Array[Vector2i]) -> void:
	cells.clear()
	walls.clear()
	occupants.clear()
	highlights.clear()

	for col in width:
		for row in height:
			cells[offset_to_axial(Vector2i(col, row))] = true

	for w in wall_offsets:
		var c := offset_to_axial(w)
		if cells.has(c):
			walls[c] = true

	queue_redraw()


# (column, row) on a rectangular flat-top board -> axial (q, r)
func offset_to_axial(offset: Vector2i) -> Vector2i:
	var q := offset.x
	var r := offset.y - (offset.x - (offset.x & 1)) / 2
	return Vector2i(q, r)


# COORDINATE MATHS

func cell_to_world(cell: Vector2i) -> Vector2:
	var x := hex_size * 1.5 * cell.x
	var y := hex_size * sqrt(3.0) * (cell.y + cell.x / 2.0)
	return to_global(Vector2(x, y))


# Takes a LOCAL position (use get_local_mouse_position())
func local_to_cell(p: Vector2) -> Vector2i:
	var q := (2.0 / 3.0 * p.x) / hex_size
	var r := (-1.0 / 3.0 * p.x + sqrt(3.0) / 3.0 * p.y) / hex_size
	return _axial_round(q, r)


func _axial_round(q: float, r: float) -> Vector2i:
	var s := -q - r
	var rq := roundf(q)
	var rr := roundf(r)
	var rs := roundf(s)
	var dq := absf(rq - q)
	var dr := absf(rr - r)
	var ds := absf(rs - s)
	if dq > dr and dq > ds:
		rq = -rr - rs
	elif dr > ds:
		rr = -rq - rs
	return Vector2i(int(rq), int(rr))


func distance(a: Vector2i, b: Vector2i) -> int:
	var d := a - b
	return (absi(d.x) + absi(d.y) + absi(d.x + d.y)) / 2


func neighbours(cell: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for dir in DIRECTIONS:
		var n := cell + dir
		if cells.has(n):
			result.append(n)
	return result


# QUERIES

func is_walkable(cell: Vector2i) -> bool:
	return cells.has(cell) and not walls.has(cell) and not occupants.has(cell)


func get_unit_at(cell: Vector2i) -> BaseCharacter:
	return occupants.get(cell, null)


# Every cell reachable within max_steps, as { cell: steps }. Units and walls block.
func get_reachable(start: Vector2i, max_steps: int) -> Dictionary:
	var steps := { start: 0 }
	var frontier: Array[Vector2i] = [start]
	while not frontier.is_empty():
		var current: Vector2i = frontier.pop_front()
		if steps[current] >= max_steps:
			continue
		for n in neighbours(current):
			if steps.has(n) or not is_walkable(n):
				continue
			steps[n] = steps[current] + 1
			frontier.append(n)
	return steps


# Shortest path, NOT including start. Empty if there is no path.
func find_path(start: Vector2i, goal: Vector2i) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	if start == goal or not is_walkable(goal):
		return path

	var came_from := { start: start }
	var frontier: Array[Vector2i] = [start]
	while not frontier.is_empty():
		var current: Vector2i = frontier.pop_front()
		if current == goal:
			break
		for n in neighbours(current):
			if came_from.has(n) or not is_walkable(n):
				continue
			came_from[n] = current
			frontier.append(n)

	if not came_from.has(goal):
		return path

	var step := goal
	while step != start:
		path.push_front(step)
		step = came_from[step]
	return path


# Walls block line of sight. Units do not (yet).
func has_line_of_sight(a: Vector2i, b: Vector2i) -> bool:
	var n := distance(a, b)
	if n <= 1:
		return true
	var nudge := Vector2(1e-6, 2e-6)   # stops the line running exactly along hex edges
	var pa := Vector2(a) + nudge
	var pb := Vector2(b) + nudge
	for i in range(1, n):
		var p := pa.lerp(pb, float(i) / n)
		if walls.has(_axial_round(p.x, p.y)):
			return false
	return true


# Could an action hit `to` if the user stood on `from`? (range + line of sight)
func can_hit_from(from: Vector2i, to: Vector2i, action: ActionData) -> bool:
	var d := distance(from, to)
	if d < action.min_range or d > action.max_range:
		return false
	if action.requires_line_of_sight and not has_line_of_sight(from, to):
		return false
	return true


# UNITS

func place_unit(unit: BaseCharacter, cell: Vector2i) -> bool:
	if not is_walkable(cell):
		push_error("Can't place %s on %s" % [unit.name, cell])
		return false
	occupants[cell] = unit
	unit.cell = cell
	unit.grid = self
	unit.global_position = cell_to_world(cell)
	if not unit.character_died.is_connected(_on_unit_died):
		unit.character_died.connect(_on_unit_died)
	return true


# Updates the board only. BaseCharacter.move_to() handles the rules and the signal.
func move_unit(unit: BaseCharacter, path: Array[Vector2i]) -> void:
	if path.is_empty():
		return
	occupants.erase(unit.cell)
	unit.cell = path.back()
	occupants[unit.cell] = unit


func _on_unit_died(unit: BaseCharacter) -> void:
	if occupants.get(unit.cell) == unit:
		occupants.erase(unit.cell)
	queue_redraw()


# DRAWING

func set_highlights(new_highlights: Dictionary) -> void:
	highlights = new_highlights
	queue_redraw()


func _draw() -> void:
	for cell in cells:
		var centre := to_local(cell_to_world(cell))
		var points := _hex_corners(centre)
		draw_colored_polygon(points, wall_color if walls.has(cell) else floor_color)
		if highlights.has(cell):
			draw_colored_polygon(points, highlights[cell])
		points.append(points[0])
		draw_polyline(points, line_color, 1.5)


func _hex_corners(centre: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 6:
		var angle := deg_to_rad(60.0 * i)   # flat-top: first corner points right
		points.append(centre + Vector2(cos(angle), sin(angle)) * hex_size)
	return points


func _unhandled_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		var cell := local_to_cell(get_local_mouse_position())
		if cells.has(cell):
			cell_clicked.emit(cell)
