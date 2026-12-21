extends AnimatedSprite2D

@onready var character: BaseCharacter = get_parent()


func _ready() -> void:
	character.action_performed.connect(func(_u, action, _t, _r): _play(action.animation))
	character.damaged.connect(func(_amount, _crit): _play(&"hurt"))
	character.attack_missed.connect(func(_attacker): _play(&"dodge"))
	character.character_died.connect(func(_c): _play(&"die"))
	character.moved.connect(_on_moved)
	animation_finished.connect(_on_animation_finished)
	_play(&"idle")


# Slides the character hex by hex along the path it walked
func _on_moved(world_points: Array) -> void:
	_play(&"walk")
	var tween := character.create_tween()
	for point in world_points:
		tween.tween_property(character, "global_position", point, 0.15)
	tween.finished.connect(func(): _play(&"idle"))


func _on_animation_finished() -> void:
	if animation != &"die":
		_play(&"idle")


func _play(anim: StringName) -> void:
	if sprite_frames and sprite_frames.has_animation(anim):
		play(anim)
