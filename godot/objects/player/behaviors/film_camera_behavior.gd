class_name FilmCameraBehavior
extends PlayerBehavior

## TODO major gameplay behavior

func _init(_player: Player) -> void:
    super._init(_player)
    behaviorName = &"film_camera"

func can_act() -> bool: return true
func start_action() -> void: pass
func process_action(_delta: float) -> void: pass
func stop_action() -> void: pass
