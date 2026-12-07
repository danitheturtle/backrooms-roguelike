class_name FlashlightBehavior
extends PlayerBehavior

const cannotTransitionFrom: Array[StringName] = [&"drag", &"grab", &"vault", &"climb", &"rope", &"film_camera"]

var light: SpotLight3D
var offset: Vector3 = Vector3.ZERO

func player_ready() -> void:
    light = p.get_node("Camera/Flashlight")
    offset = light.position

func reinit() -> void:
    active = false
    if light != null:
        light.visible = false
        light.position = offset

func can_act() -> bool:
    return p.currentAction == Player.PlayerAction.FLASHLIGHT && !active && pb.none(cannotTransitionFrom)

func start_action() -> void:
    if active: return
    active = true
    light.visible = true

func stop_action() -> void:
    if !active: return
    active = false
    light.visible = false

func on_player_action_switched(_nextAction: Player.PlayerAction) -> void:
    if active && _nextAction == Player.PlayerAction.FLASHLIGHT:
        stop_action()
    elif can_act():
        start_action()
