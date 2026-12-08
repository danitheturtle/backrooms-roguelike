class_name StandBehavior
extends PlayerBehavior

# Standing is the default player state

const cannotTransitionFrom: Array[StringName] = [&"vault"]
const mutuallyExclusiveWith: Array[StringName] = [&"crawl", &"crouch", &"squeeze"]

func _init(_player: Player) -> void:
    super._init(_player)
    behaviorName = &"stand"

func reinit() -> void:
    # only behavior active by default
    active = true

func can_act() -> bool:
    return !active && pb.none(cannotTransitionFrom) && p.can_shape_change()

func start_action() -> void:
    if active: return
    active = true
    pb.stop(mutuallyExclusiveWith)
    p.set_default_positions()
    p.behavior_started.emit(behaviorName)
