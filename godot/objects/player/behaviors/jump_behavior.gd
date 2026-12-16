class_name JumpBehavior
extends PlayerBehavior

const COYOTE_TIMER_LENGTH: float = 0.3

const maybeTransitionFrom: Array[StringName] = [&"squeeze", &"climb", &"rope"]
const cannotTransitionFrom: Array[StringName] = [&"vault", &"crouch", &"crawl", &"film_camera"]
const mutuallyExclusiveWith: Array[StringName] = [&"drag", &"climb", &"rope", &"squeeze"]

var unhandledInput: bool
var secondInput: bool
var onFloorLastFrame: bool
var jumpedFromClimbable: bool
var coyoteTimer: float

func _init(_player: Player) -> void:
    super._init(_player)
    behaviorName = &"jump"

func reinit() -> void:
    active = false
    unhandledInput = false
    secondInput = false
    onFloorLastFrame = true
    coyoteTimer = COYOTE_TIMER_LENGTH

func can_act() -> bool:
    if active || pb.some(cannotTransitionFrom):
        return false
    if pb.some(maybeTransitionFrom):
        if pb.shimmy.active:
            return true
        if !jumpedFromClimbable && (pb.climb.active || pb.rope.active):
            return true
        return false
    else:
        return onFloorLastFrame || coyoteTimer > 0.0

func start_action() -> void:
    if active || unhandledInput: return
    active = true
    jumpedFromClimbable = pb.climb.active || pb.rope.active
    coyoteTimer = 0.0
    pb.stop(mutuallyExclusiveWith)
    pb.stand.start_action()
    pb.target.stop_if_target_is_holdable()
    p.behavior_started.emit(behaviorName)
    var smallerJumpFromClimbable = 1.0 if !jumpedFromClimbable else 0.66
    p.velocity += Vector3(0, smallerJumpFromClimbable * p.JUMP_IMPULSE - p.velocity.y, 0)

func process_action(_delta: float) -> void:
    # edge detect landing on floor to stop jump & vault
    var onFloorThisFrame = p.is_on_floor()
    if (onFloorThisFrame && !onFloorLastFrame):
        stop_action()
        jumpedFromClimbable = false
        if pb.sprint.can_act() && Input.is_action_pressed("sprint"):
            pb.sprint.start_action()
    onFloorLastFrame = onFloorThisFrame
    if !onFloorThisFrame && coyoteTimer > 0.0 && !active:
        coyoteTimer -= _delta
    # jump starting is synced to physics instead of called directly
    if unhandledInput && can_act():
        unhandledInput = false
        start_action()

func stop_action() -> void:
    if !active: return
    active = false
    unhandledInput = false
    secondInput = false
    onFloorLastFrame = true
    pb.vault.unhandledInput = false
    coyoteTimer = COYOTE_TIMER_LENGTH
    p.behavior_stopped.emit(behaviorName)
