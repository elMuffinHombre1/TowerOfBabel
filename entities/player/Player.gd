class_name Player
extends BaseCharacter

# Player-controlled character.
# Keeps Xpwag's Player API (player_attack, player_heavy_attack, player_special_attack,
# player_use_item, player_end_turn and the player_action_performed signal) on top of
# the combat system's BaseCharacter. Costs, range and damage come from the ActionData
# resources in `actions` (slot 0 = basic attack, slot 1 = special, items after).


# ==================================================
# SIGNALS
# ==================================================

signal player_action_performed(action_name: String)


# ==================================================
# PLAYER CONFIGURATION
# ==================================================

const BASIC_SLOT := 0
const SPECIAL_SLOT := 1

@export_category("Player Configuration")

# Optional extra attack. Make an ActionData .tres (kind ATTACK) and drag it in here.
@export var heavy_attack: ActionData


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:

	is_player_controlled = true

	if stats == null:
		push_error("Player is missing CharacterStats!")

	super._ready()

	print("Player initialized: ", name)


# Every successful action (menu, keys or the functions below) fires the signal
func perform_action(action: ActionData, target: BaseCharacter = null) -> bool:

	if not super.perform_action(action, target):
		return false

	player_action_performed.emit(action.display_name)

	return true


# ==================================================
# PLAYER BASIC ATTACK
# ==================================================

func player_attack(target: BaseCharacter) -> bool:

	return perform_action(_action_in_slot(BASIC_SLOT), target)


# ==================================================
# PLAYER HEAVY ATTACK
# ==================================================

func player_heavy_attack(target: BaseCharacter) -> bool:

	if heavy_attack == null:
		print("No heavy attack set up yet")
		return false

	return perform_action(heavy_attack, target)


# ==================================================
# PLAYER SPECIAL ATTACK
# ==================================================

func player_special_attack(target: BaseCharacter) -> bool:

	var special := _action_in_slot(SPECIAL_SLOT)

	if special and is_turn_active and current_ap < special.ap_cost:
		print("Not enough Action Points!")
		return false

	return perform_action(special, target)


# ==================================================
# PLAYER USE ITEM
# ==================================================

# Items are consumable ActionData resources (e.g. potion.tres)
func player_use_item(item: ActionData, _target: BaseCharacter = null) -> bool:

	return perform_action(item)


# ==================================================
# PLAYER END TURN
# ==================================================

func player_end_turn() -> void:

	if not is_turn_active:
		return

	end_turn()

	print(name, " ended their turn!")


# ==================================================
# INVENTORY (potions come from the run's inventory)
# ==================================================

func get_item_count(item_id: StringName) -> int:

	return RunState.item_count(item_id)


func consume_item(item_id: StringName) -> bool:

	return RunState.remove_item(item_id)


# ==================================================
# HELPERS
# ==================================================

func _action_in_slot(slot: int) -> ActionData:

	if slot < actions.size():
		return actions[slot]

	return null
