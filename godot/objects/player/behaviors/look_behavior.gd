class_name LookBehavior
extends PlayerBehavior

# this behavior does not have an active state

const cannotTransitionFrom: Array[StringName] = [&"rotate"]

func _init(_player: Player) -> void:
    super._init(_player)
    behaviorName = &"look"

func can_act() -> bool:
    return pb.none(cannotTransitionFrom)

func process_action(_delta: float) -> void:
    # handle camera rotation. skip if input is being used for object rotation
    if can_act():
        var cameraVelocity = -GameSettings.CameraSensitivity
        if (pb.grab.active || pb.drag.active):
            cameraVelocity *= p.SLOWED_CAMERA_DAMPING
        elif (pb.film_camera.active):
            cameraVelocity *= pb.film_camera.angularDamping
        if (p.lookDir.y < 0 && p.camera.rotation_degrees.x < 85) || (p.lookDir.y > 0 && p.camera.rotation_degrees.x > -85):
            p.camera.rotate_x(p.lookDir.y * cameraVelocity)
        p.rotate_y(p.lookDir.x * cameraVelocity)
        if (InputManager.mouseCaptured):
            p.lookDir = Vector2.ZERO
