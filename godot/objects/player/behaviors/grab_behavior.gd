class_name GrabBehavior
extends PlayerBehavior

const cannotTransitionFrom: Array[StringName] = [&"drag", &"jump", &"vault", &"crawl", &"squeeze", &"sprint", &"climb",&"film_camera"]
const mutuallyExclusiveWith: Array[StringName] = [&"target", &"flashlight"]

var grabArm: SpringArm3D
var grabAnchor: Marker3D
var grabbedRef: Holdable
var grabbedInitialDamp: float
var justGrabbed: bool
var justDroppedRef: Holdable
var grabArmShapeRadius: float

func get_active() -> bool: return grabbedRef != null

func set_active(_nextVal: bool) -> void: pass

func _init(_player: Player) -> void:
    super._init(_player)
    behaviorName = &"grab"

func player_ready() -> void:
    grabArm = p.get_node("Camera/GrabArm")
    grabAnchor = p.get_node("Camera/GrabArm/GrabAnchor")
    grabArmShapeRadius = grabArm.shape.radius

func reinit() -> void:
    justGrabbed = false
    grabbedInitialDamp = 0.0
    if active:
        grabbedRef.interact_stop()
        justDroppedRef = grabbedRef
        grabbedRef = null

func can_act() -> bool:
    if (!active && pb.target.ref is Holdable && pb.none(cannotTransitionFrom) && pb.jump.onFloorLastFrame):
        if p.currentAction == Player.PlayerAction.ROPE && !pb.rope.active: return false
        return not (pb.target.ref.mass > p.MAX_GRAB_MASS)
    else:
        return false

func start_action() -> void:
    if active: return
    grabbedRef = pb.target.ref.interact_start(player)
    grabbedInitialDamp = grabbedRef.angular_damp
    grabbedRef.angular_damp = p.GRABBED_DAMP_FACTOR
    grabArm.spring_length = pb.target.ref.heldDistance
    grabArm.shape.radius = pb.target.ref.heldCollisionRadius
    if p.currentAction != Player.PlayerAction.HOLD:
        p.action_switched.emit(Player.PlayerAction.HOLD)
    # causes visual bug as spring arm rapidly shifts if we don't wait a frame
    await p.get_tree().process_frame
    justGrabbed = true
    pb.stop(mutuallyExclusiveWith)
    p.behavior_started.emit(behaviorName)
    # always rotate on pickup
    pb.rotate.start_action()

func process_action(_delta: float) -> void:
    if justDroppedRef != null:
        no_collision_till_player_exits()
    if !active || pb.throw.unhandledInput: return
    # account for objects not grabbed from their default origin
    var grabbedObjectOrigin = grabbedRef.get_node_or_null("GrabOrigin")
    var fromPos = grabbedRef.global_position if grabbedObjectOrigin == null else grabbedObjectOrigin.global_position
    var toPos = grabAnchor.global_position
    # if player is too far, drop object
    var nextTravelDistanceSq: float = (toPos - fromPos).length_squared()
    if nextTravelDistanceSq > grabbedRef.heldDistance * grabbedRef.heldDistance * 2:
        stop_action()
    else:
        grabbedRef.linear_velocity = (toPos - fromPos) / _delta + p.velocity

func stop_action() -> void:
    if !active: return
    pb.rotate.stop_action()
    if pb.climb.active:
        pb.climb.climbedRef.del_collision_exception(grabbedRef)
    grabbedRef.angular_damp = grabbedInitialDamp
    grabbedRef.linear_velocity = Vector3.ZERO
    grabbedRef.angular_velocity = Vector3.ZERO
    reinit()
    grabArm.spring_length = p.TARGETING_DISTANCE
    grabArm.shape.radius = grabArmShapeRadius
    p.behavior_stopped.emit(behaviorName)

func increase_held_distance() -> void:
    grabArm.spring_length = min(grabbedRef.maxHeldDistance, grabArm.spring_length + grabbedRef.heldDistanceStep)

func decrease_held_distance() -> void:
    grabArm.spring_length = max(grabbedRef.heldCollisionRadius * 1.5, grabArm.spring_length - grabbedRef.heldDistanceStep)

func no_collision_till_player_exits() -> void:
    if p.nearbyBodies.has(justDroppedRef):
        justDroppedRef.add_collision_exception(player)
    else:
        justDroppedRef.del_collision_exception(player)
        justDroppedRef = null
