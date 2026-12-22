extends Node3D

# Root script of BattleTest.tscn.
# Builds the 3D hex board from an EncounterData, places everyone, starts the fight,
# drives the camera, and prints the battle to the Output panel.
#
# Your turn:  click a BLUE hex to move (once, before attacking)
#             menu (bottom right): 1 Basic Attack, 2 Special Attack, 3 Items, 4 End Turn
#             after picking an attack, click a RED enemy (Esc cancels)
# Camera:     Tab = shoulder view, mouse wheel = zoom, Q / E = rotate

const MOVE_COLOR := Color(0.2, 0.5, 1.0, 0.45)
const TARGET_COLOR := Color(1.0, 0.15, 0.15, 0.55)
const SELF_COLOR := Color(1.0, 0.85, 0.2, 0.5)

@export var encounter: EncounterData

@onready var turn_manager: TurnManager = $TurnManager
@onready var post_combat: PostCombat = $PostCombat
@onready var grid: HexGrid = $HexGrid
@onready var camera_rig: CameraRig = $CameraRig

var player: BaseCharacter = null
var selected_slot: int = -1   # -1 = no attack picked, 0 = basic, 1 = special
var menu: ActionMenu


func _ready() -> void:
	if encounter == null:
		encounter = EncounterData.new()   # default 9x7 test board

	grid.build(encounter.grid_width, encounter.grid_height, encounter.walls)
	camera_rig.frame_board(grid)

	# Spawn the encounter's enemies as children of this scene
	for enemy_scene in encounter.enemies:
		add_child(enemy_scene.instantiate(), true)

	# Collect everyone (enemies already in the scene count too) and place them
	var participants: Array[BaseCharacter] = []
	var player_spawn := 0
	var enemy_spawn := 0
	for child in get_children():
		if not (child is BaseCharacter):
			continue
		participants.append(child)
		_hook_logging(child)

		if child.is_player_controlled:
			player = child
			_place(child, encounter.player_spawns, player_spawn)
			player_spawn += 1
		else:
			_place(child, encounter.enemy_spawns, enemy_spawn)
			enemy_spawn += 1

	menu = ActionMenu.new()
	add_child(menu)
	menu.attack_selected.connect(_on_attack_selected)
	menu.attack_cancelled.connect(_on_attack_cancelled)
	menu.item_used.connect(_on_item_used)
	menu.end_turn_pressed.connect(func(): player.end_turn())

	turn_manager.round_started.connect(_on_round_started)
	turn_manager.turn_started.connect(_on_turn_started)
	turn_manager.battle_ended.connect(_on_battle_ended)
	post_combat.rewards_granted.connect(_on_rewards_granted)
	grid.cell_clicked.connect(_on_cell_clicked)
	if player:
		player.turn_ended.connect(_on_player_turn_ended)

	turn_manager.start_battle(participants)


func _place(unit: BaseCharacter, spawns: Array[Vector2i], index: int) -> void:
	if index >= spawns.size():
		push_error("Not enough spawn points in the encounter for %s" % unit.name)
		return
	grid.place_unit(unit, grid.offset_to_axial(spawns[index]))
	unit.get_node("Visual").face(grid.get_center())   # everyone starts facing the middle


# PLAYER INPUT

func _on_cell_clicked(cell: Vector2i) -> void:
	if player == null or not player.is_turn_active:
		return

	var unit := grid.get_unit_at(cell)
	if unit != null and not unit.is_player_controlled:
		var action := _selected_action()
		if action == null:
			print("  Pick an attack from the menu first (1 or 2)")
		elif not player.perform_action(action, unit):
			print("  Can't hit %s with %s (out of range, no line of sight, or not enough AP)" % [unit.name, action.display_name])
	elif unit == null:
		if not player.move_to(cell):
			print("  Can't move there")

	_after_player_action()


func _on_player_turn_ended(_unit: BaseCharacter) -> void:
	selected_slot = -1
	menu.hide_menu()
	_refresh_highlights()


func _on_attack_selected(slot: int) -> void:
	selected_slot = slot
	_refresh_highlights()


func _on_attack_cancelled() -> void:
	selected_slot = -1
	_refresh_highlights()


func _on_item_used(action: ActionData) -> void:
	if not player.perform_action(action):
		print("  Can't use %s right now" % action.display_name)
	_after_player_action()


func _after_player_action() -> void:
	if player.is_turn_active:
		menu.refresh()
	_refresh_highlights()


func _selected_action() -> ActionData:
	if selected_slot >= 0 and selected_slot < player.actions.size():
		return player.actions[selected_slot]
	return null


# HIGHLIGHTS: blue = can move, red = can attack, yellow = you

func _refresh_highlights() -> void:
	var marks := {}
	if player and player.is_alive and player.is_turn_active:
		if player.can_move():
			for c in player.get_reachable_cells():
				marks[c] = MOVE_COLOR

		var action := _selected_action()
		if action and action.kind == ActionData.Kind.ATTACK and player.can_use(action):
			for unit in turn_manager.units:
				if unit.is_alive and not unit.is_player_controlled and player.is_in_range(action, unit):
					marks[unit.cell] = TARGET_COLOR

		marks[player.cell] = SELF_COLOR
	grid.set_highlights(marks)


# LOGGING

func _hook_logging(c: BaseCharacter) -> void:
	c.action_performed.connect(_on_action_performed)
	c.health_changed.connect(_on_health_changed.bind(c))
	c.character_died.connect(_on_character_died)
	c.moved.connect(_on_moved.bind(c))


func _on_moved(_points: Array, c: BaseCharacter) -> void:
	print("  %s moves to %s" % [c.name, c.cell])
	camera_rig.set_active(c, _nearest_opponent_position(c))


func _on_round_started(round_number: int) -> void:
	print("\n=== Round %d ===" % round_number)


func _on_turn_started(unit: BaseCharacter) -> void:
	print("\n%s's turn  (AP %d/%d, move %d)" % [unit.name, unit.current_ap, unit.stats.max_ap, unit.get_move_range()])
	if unit == player:
		selected_slot = -1
		menu.show_for(player)
	else:
		menu.hide_menu()
	camera_rig.set_active(unit, _nearest_opponent_position(unit))
	_refresh_highlights()


func _nearest_opponent_position(unit: BaseCharacter) -> Vector3:
	var best := grid.get_center()
	var best_d := INF
	for other in turn_manager.units:
		if other.is_alive and other.is_player_controlled != unit.is_player_controlled:
			var d := unit.global_position.distance_to(other.global_position)
			if d < best_d:
				best_d = d
				best = other.global_position
	return best


func _on_action_performed(user: BaseCharacter, action: ActionData, target: BaseCharacter, result: Dictionary) -> void:
	if action.kind == ActionData.Kind.ATTACK and target and target != user:
		camera_rig.play_action_shot(user, target)
	if action.kind != ActionData.Kind.ATTACK:
		print("  %s uses %s" % [user.name, action.display_name])
	elif result["hit"]:
		var crit := "  CRIT!" if result["crit"] else ""
		print("  %s -> %s on %s: %d dmg%s" % [user.name, action.display_name, target.name, result["damage"], crit])
	else:
		print("  %s -> %s on %s: MISS" % [user.name, action.display_name, target.name])


func _on_health_changed(hp: int, max_hp: int, c: BaseCharacter) -> void:
	print("    %s HP %d/%d" % [c.name, hp, max_hp])


func _on_character_died(c: BaseCharacter) -> void:
	print("    %s dies" % c.name)


func _on_battle_ended(player_won: bool) -> void:
	print("\n*** %s ***" % ("VICTORY" if player_won else "DEFEAT - run reset"))
	grid.set_highlights({})
	menu.hide_menu()


func _on_rewards_granted(gold: int, items: Dictionary) -> void:
	print("Rewards: %d gold, items %s | Run total: %d gold, inventory %s" % [gold, items, RunState.gold, RunState.inventory])
