extends Node3D

# Root script of BattleTest.tscn.
# Builds the 3D hex board from an EncounterData, places everyone, starts the fight,
# drives the camera, and logs the battle to the on-screen combat log (top right)
# and the Output panel. The player's HP and AP are shown top left.
#
# Your turn (command menu, bottom right):
#   1 Move            camera zooms out, click a BLUE hex
#   2 Basic Attack    click a RED enemy, or Tab / arrow keys to cycle and Enter to confirm
#   3 Special Attack  same
#   4 Items           potions etc.
#   5 End Turn
#   Esc cancels Move or an attack. Hold Space to peek at the whole board.

const MOVE_COLOR := Color(0.2, 0.5, 1.0, 0.45)
const TARGET_COLOR := Color(1.0, 0.15, 0.15, 0.45)
const FOCUS_COLOR := Color(1.0, 0.1, 0.1, 0.85)
const SELF_COLOR := Color(1.0, 0.85, 0.2, 0.5)
const CLICK_RADIUS := 70.0   # pixels: how close to an enemy a click must be

@export var encounter: EncounterData

@onready var turn_manager: TurnManager = $TurnManager
@onready var post_combat: PostCombat = $PostCombat
@onready var grid: HexGrid = $HexGrid
@onready var camera_rig: CameraRig = $CameraRig

var player: BaseCharacter = null
var menu: ActionMenu
var hud: PlayerHud
var combat_log: CombatLog

var move_mode: bool = false
var selected_slot: int = -1            # -1 = no attack picked, 0 = basic, 1 = special
var targets: Array[BaseCharacter] = [] # enemies the selected attack can hit
var target_index: int = 0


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
		_hook_unit(child)

		if child.is_player_controlled:
			player = child
			_place(child, encounter.player_spawns, player_spawn)
			player_spawn += 1
		else:
			_place(child, encounter.enemy_spawns, enemy_spawn)
			enemy_spawn += 1

	hud = PlayerHud.new()
	add_child(hud)
	if player:
		hud.track(player)
	combat_log = CombatLog.new()
	add_child(combat_log)

	menu = ActionMenu.new()
	add_child(menu)
	menu.move_selected.connect(_on_move_selected)
	menu.attack_selected.connect(_on_attack_selected)
	menu.selection_cancelled.connect(_on_selection_cancelled)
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


# TURNS AND CAMERA

func _on_turn_started(unit: BaseCharacter) -> void:
	print("\n%s's turn  (AP %d/%d, move %d)" % [unit.name, unit.current_ap, unit.stats.max_ap, unit.get_move_range()])
	_reset_selection()
	camera_rig.show_behind(unit, _nearest_opponent(unit))
	if unit == player:
		menu.show_for(player)
	else:
		menu.hide_menu()
	_refresh_highlights()


func _on_player_turn_ended(_unit: BaseCharacter) -> void:
	_reset_selection()
	menu.hide_menu()
	_refresh_highlights()


# Every walk: chase the walker, then settle back behind them facing the nearest foe
func _on_unit_moved(points: Array, unit: BaseCharacter) -> void:
	_log("%s moves %d hexes" % [unit.name, points.size()], unit)
	camera_rig.show_chase(unit)
	var walk_time: float = points.size() * unit.get_node("Visual").step_time
	await get_tree().create_timer(walk_time + 0.2).timeout
	if unit.is_alive and unit.is_turn_active:
		camera_rig.show_behind(unit, _nearest_opponent(unit))


func _on_action_performed(user: BaseCharacter, action: ActionData, target: BaseCharacter, result: Dictionary) -> void:
	# Only your attacks get a camera shot; enemy attacks play out in the current view
	if action.kind == ActionData.Kind.ATTACK and target and target != user and user.is_player_controlled:
		camera_rig.show_attack(user, target)      # push in behind you

	if action.kind != ActionData.Kind.ATTACK:
		_log("%s uses %s" % [user.name, action.display_name], user)
	elif result["hit"]:
		var crit := "  CRIT!" if result["crit"] else ""
		_log("%s: %s on %s, %d dmg%s" % [user.name, action.display_name, target.name, result["damage"], crit], user)
	else:
		_log("%s: %s on %s, miss" % [user.name, action.display_name, target.name], user)


func _nearest_opponent(unit: BaseCharacter) -> BaseCharacter:
	var best: BaseCharacter = null
	var best_d := INF
	for other in turn_manager.units:
		if other.is_alive and other.is_player_controlled != unit.is_player_controlled:
			var d := unit.global_position.distance_to(other.global_position)
			if d < best_d:
				best_d = d
				best = other
	return best


# MENU CHOICES

func _on_move_selected() -> void:
	_reset_selection()
	move_mode = true
	camera_rig.show_overview()   # zoom out to pick a hex
	_refresh_highlights()


func _on_attack_selected(slot: int) -> void:
	_reset_selection()
	selected_slot = slot
	var action := _selected_action()
	for unit in turn_manager.units:
		if unit.is_alive and not unit.is_player_controlled and player.is_in_range(action, unit):
			targets.append(unit)
	# start on the closest target
	targets.sort_custom(func(a, b): return player.global_position.distance_to(a.global_position) < player.global_position.distance_to(b.global_position))
	if targets.is_empty():
		_log("No enemy in range for %s" % action.display_name)
		camera_rig.show_behind(player, _nearest_opponent(player))
	else:
		_focus_target(0)
	_refresh_highlights()


func _on_selection_cancelled() -> void:
	_reset_selection()
	camera_rig.show_behind(player, _nearest_opponent(player))
	_refresh_highlights()


func _on_item_used(action: ActionData) -> void:
	if not player.perform_action(action):
		_log("Can't use %s right now" % action.display_name)
	_after_player_action()


func _reset_selection() -> void:
	move_mode = false
	selected_slot = -1
	targets.clear()
	target_index = 0


func _selected_action() -> ActionData:
	if selected_slot >= 0 and selected_slot < player.actions.size():
		return player.actions[selected_slot]
	return null


func _focus_target(index: int) -> void:
	target_index = wrapi(index, 0, targets.size())
	camera_rig.show_behind(player, targets[target_index])
	_refresh_highlights()


func _confirm_attack(target: BaseCharacter) -> void:
	var action := _selected_action()
	if action and player.perform_action(action, target):
		return   # attacking ends the turn
	_log("Can't hit %s with %s" % [target.name, action.display_name if action else "nothing"])
	_after_player_action()


func _after_player_action() -> void:
	if player.is_turn_active:
		menu.refresh()
	_refresh_highlights()


# MOUSE AND KEYS

# Floor clicks (from HexGrid) are only used for moving
func _on_cell_clicked(cell: Vector2i) -> void:
	if not move_mode or player == null or not player.is_turn_active:
		return
	if player.move_to(cell):
		move_mode = false
		menu.clear_selection()
	else:
		_log("Can't move there")
	_after_player_action()


func _unhandled_input(event: InputEvent) -> void:
	if player == null or not player.is_turn_active or selected_slot < 0 or targets.is_empty():
		return

	# Click near an enemy on screen to attack it (works from the low camera too)
	var click := event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		var picked := _enemy_under_mouse(click.position)
		if picked:
			get_viewport().set_input_as_handled()
			_confirm_attack(picked)
		return

	var key := event as InputEventKey
	if key and key.pressed and not key.echo:
		match key.keycode:
			KEY_TAB, KEY_RIGHT, KEY_D:
				_focus_target(target_index + 1)
			KEY_LEFT, KEY_A:
				_focus_target(target_index - 1)
			KEY_ENTER, KEY_KP_ENTER:
				_confirm_attack(targets[target_index])
			_:
				return
		get_viewport().set_input_as_handled()


func _enemy_under_mouse(mouse: Vector2) -> BaseCharacter:
	var cam := get_viewport().get_camera_3d()
	var best: BaseCharacter = null
	var best_d := CLICK_RADIUS
	for unit in targets:
		var chest := unit.global_position + Vector3.UP * 0.9
		if cam.is_position_behind(chest):
			continue
		var d := cam.unproject_position(chest).distance_to(mouse)
		if d < best_d:
			best_d = d
			best = unit
	return best


# HIGHLIGHTS: blue = can move, red = can hit (bright = focused), yellow = you

func _refresh_highlights() -> void:
	var marks := {}
	if player and player.is_alive and player.is_turn_active:
		if move_mode and player.can_move():
			for c in player.get_reachable_cells():
				marks[c] = MOVE_COLOR
		for i in targets.size():
			if targets[i].is_alive:
				marks[targets[i].cell] = FOCUS_COLOR if i == target_index else TARGET_COLOR
		marks[player.cell] = SELF_COLOR
	grid.set_highlights(marks)


# LOGGING: every line goes to the on-screen combat log and the Output panel

func _log(text: String, unit: BaseCharacter = null) -> void:
	print("  " + text)
	var who := "system"
	if unit:
		who = "player" if unit.is_player_controlled else "enemy"
	combat_log.add_line(text, who)


func _hook_unit(c: BaseCharacter) -> void:
	c.action_performed.connect(_on_action_performed)
	c.health_changed.connect(_on_health_changed.bind(c))
	c.character_died.connect(_on_character_died)
	c.moved.connect(_on_unit_moved.bind(c))


func _on_round_started(round_number: int) -> void:
	print("")
	_log("Round %d" % round_number)


func _on_health_changed(hp: int, max_hp: int, c: BaseCharacter) -> void:
	print("    %s HP %d/%d" % [c.name, hp, max_hp])


func _on_character_died(c: BaseCharacter) -> void:
	_log("%s is defeated" % c.name, c)


func _on_battle_ended(player_won: bool) -> void:
	_log("Victory!" if player_won else "Defeat. The run resets.")
	grid.set_highlights({})
	menu.hide_menu()
	camera_rig.show_overview()


func _on_rewards_granted(gold: int, items: Dictionary) -> void:
	var loot := "  + a potion" if items.has(&"potion") else ""
	_log("Rewards: %d gold%s" % [gold, loot])
	print("  Run total: %d gold, inventory %s" % [RunState.gold, RunState.inventory])
