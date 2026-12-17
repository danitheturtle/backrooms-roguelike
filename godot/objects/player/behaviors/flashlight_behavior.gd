class_name FlashlightBehavior
extends PlayerBehavior



const cannotTransitionFrom: Array[StringName] = [&"film_camera"]

var light: SpotLight3D
var offset: Vector3 = Vector3.ZERO

func _init(_player: Player) -> void:
    super._init(_player)
    behaviorName = &"flashlight"

func player_ready() -> void:
    light = p.get_node("%Handheld/Flashlight")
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
    p.behavior_started.emit(behaviorName)

func stop_action() -> void:
    if !active: return
    active = false
    light.visible = false
    p.behavior_stopped.emit(behaviorName)

func on_action_switched(_nextAction: Player.PlayerAction) -> void:
    if active && _nextAction == Player.PlayerAction.FLASHLIGHT:
        stop_action()
    elif can_act():
        start_action()

func zoom_in() -> void:
    pass

func zoom_out() -> void:
    pass
