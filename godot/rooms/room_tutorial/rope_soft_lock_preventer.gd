extends Area3D

@export var controlledRope: Rope
@export var resetDetector: Area3D

var playerPassedSoftlockSection: bool = false
var initialRopeCurve: Curve3D = null
var initialRopeAmmo: float = 0.0

func _ready() -> void:
    body_entered.connect(on_body_entered)
    LevelManager.level_ready.connect(on_level_ready)

func on_level_ready() -> void:
    State.player.behavior_started.connect(on_behavior_started)
    State.player.behavior_stopped.connect(on_behavior_stopped)
    resetDetector.process_mode = Node.PROCESS_MODE_DISABLED
    resetDetector.body_entered.connect(on_reset_detector_entered)
    initialRopeCurve = controlledRope.path.curve.duplicate()
    initialRopeAmmo = State.player.behaviors.rope.ammo

func on_behavior_started(_behavior: StringName) -> void:
    if _behavior == &"rope":
        resetDetector.process_mode = Node.PROCESS_MODE_DISABLED

func on_behavior_stopped(_behavior: StringName) -> void:
    if _behavior == &"rope" && !playerPassedSoftlockSection:
        resetDetector.process_mode = Node.PROCESS_MODE_INHERIT

func on_body_entered(_body: Node3D):
    if _body is Player:
        playerPassedSoftlockSection = true
        queue_free()

func on_reset_detector_entered(_body: Node3D):
    if _body is Player && !playerPassedSoftlockSection:
        controlledRope.path.curve = initialRopeCurve.duplicate()
        controlledRope.on_full_curve_updated()
        State.player.behaviors.rope.ammo = initialRopeAmmo
