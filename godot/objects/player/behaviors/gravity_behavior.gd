class_name GravityBehavior
extends PlayerBehavior

# this behavior does not have an active state

const cannotTransitionFrom: Array[StringName] = [&"climb", &"vault"]

func _init(_player: Player) -> void:
    super._init(_player)
    behaviorName = &"gravity"

func can_act() -> bool:
    return pb.none(cannotTransitionFrom)

func process_action(_delta: float) -> void:
    # apply gravity, skipping for behaviors that directly manipulate position
    if can_act():
        #apply gravity acceleration. apply more strongly if falling
        p.velocity += get_gravity_acceleration() * _delta

## expose core functionality so other behaviors can conditionally apply it
func get_gravity_acceleration() -> Vector3:
    if (p.velocity.y >= p.STRONGER_DOWNWARD_GRAVITY_THRESHOLD || pb.jump.coyoteTimer > 0.0):
        return Const.GRAVITY * Const.GRAVITY_VECTOR
    else:
        return Const.GRAVITY * p.STRONGER_GRAVITY_MULTIPLIER * Const.GRAVITY_VECTOR
