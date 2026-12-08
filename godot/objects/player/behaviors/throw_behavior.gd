class_name ThrowBehavior
extends PlayerBehavior

# this behavior does not have an active state

var unhandledInput: bool

func _init(_player: Player) -> void:
    super._init(_player)
    behaviorName = &"throw"

func reinit() -> void:
    unhandledInput = false

func can_act() -> bool:
    return pb.grab.active

func start_action() -> void:
    if !unhandledInput: return
    var thrownRef := pb.grab.grabbedRef
    pb.grab.stop_action()
    var velocityInCameraDir: Vector3 = (-p.camera.global_basis.z * thrownRef.throwImpulse)
    var throwCharge: float = 1.0
    if !Utils.equalsf(p.actionTimerStoppedAt, p.actionTimer.wait_time):
         throwCharge = max(0.35, Utils.normf(p.actionTimerStoppedAt, 0.0, p.actionTimer.wait_time))
    var lobVelocity: Vector3 = Vector3(0.0, thrownRef.throwLobFactor, 0.0)
    thrownRef.linear_velocity = (velocityInCameraDir + lobVelocity) * throwCharge
    thrownRef.on_throw()
    unhandledInput = false
    p.behavior_started.emit(behaviorName)
    p.behavior_stopped.emit(behaviorName)

func process_action(_delta: float) -> void:
    if pb.throw.can_act() && unhandledInput:
        pb.throw.start_action()
