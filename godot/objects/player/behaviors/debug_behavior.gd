class_name DebugBehavior
extends PlayerBehavior

# Standing is the default player state

const cannotTransitionFrom: Array[StringName] = [&"photo"]
#const mutuallyExclusiveWith: Array[StringName] = []

func _init(_player: Player) -> void:
    super._init(_player)
    behaviorName = &"debug"

func can_act() -> bool:
    return !active

func start_action() -> void:
    if active: return
    active = true
    # pb.stop(mutuallyExclusiveWith)
    SignalBus.release_mouse.emit()
    SignalBus.goto_overlay_menu.emit(Const.OverlayType.DEBUG)

func stop_action() -> void:
    if !active: return
    active = false
    SignalBus.capture_mouse.emit()
    SignalBus.goto_overlay_menu.emit(Const.OverlayType.ACTION_WHEEL)
