class_name SqueezeBehavior
extends PlayerBehavior

const cannotTransitionFrom: Array[StringName] = [&"crawl", &"vault", &"climb", &"rope", &"drag", &"grab", &"photo"]
const mutuallyExclusiveWith: Array[StringName] = [&"stand", &"sprint", &"crouch"]

var justSqueezed: bool

func _init(_player: Player) -> void:
    super._init(_player)
    behaviorName = &"squeeze"

func reinit() -> void:
    super.reinit()
    justSqueezed = false

func can_act() -> bool:
    if active: return false
    if (pb.none(cannotTransitionFrom) && !pb.crouch.active):
        return pb.jump.onFloorLastFrame
    elif (pb.crouch.active):
        return p.can_shape_change()
    else:
        return false

func start_action() -> void:
    if active: return
    active = true
    justSqueezed = true
    pb.stop(mutuallyExclusiveWith)
    pb.target.stop_if_target_is_holdable()
    set_positions()
    p.behavior_started.emit(behaviorName)

func stop_action() -> void:
    pb.shimmy.stop_action()
    super.stop_action()

func set_positions() -> void:
    p.set_default_positions()
    p.playerShape.radius = p.SQUEEZE_RADIUS
    pb.flashlight.light.position.x = 0
