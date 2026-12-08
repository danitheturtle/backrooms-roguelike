class_name UnstuckBehavior
extends PlayerBehavior

const mutuallyExclusiveWith: Array[StringName] = [&"vault", &"climb", &"rope"]
const cannotTransitionFrom: Array[StringName] = [&"vault", &"climb", &"rope"]

var exceptedBodies: Dictionary[CollisionObject3D, bool]

func _init(_player: Player) -> void:
    super._init(_player)
    behaviorName = &"unstuck"

func reinit() -> void:
    active = false
    exceptedBodies = {}

func can_act() -> bool:
    return !active && pb.none(mutuallyExclusiveWith) && !pb.jump.onFloorLastFrame && Utils.equalsf((p.lastPosition - p.global_transform.origin).length_squared(), 0.0, 0.00001)

func start_action() -> void:
    if active: return
    active = true
    var collidingBodies: Dictionary[CollisionObject3D, bool] = p.get_colliding_bodies()
    for nextCollider: CollisionObject3D in collidingBodies.keys():
        if nextCollider.get_collision_layer_value(1):
            exceptedBodies[nextCollider] = true
            nextCollider.add_collision_exception_with(p)
    p.behavior_started.emit(behaviorName)

func process_action(_delta: float) -> void:
    if !active: return
    var remainingColliders: Dictionary[CollisionObject3D, bool] = p.get_colliding_bodies()
    for nextException: CollisionObject3D in exceptedBodies.keys():
        if !remainingColliders.has(nextException):
            nextException.remove_collision_exception_with(p)
            exceptedBodies.erase(nextException)
    if exceptedBodies.size() == 0:
        stop_action()
