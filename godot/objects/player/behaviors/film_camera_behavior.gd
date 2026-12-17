class_name FilmCameraBehavior
extends PlayerBehavior

const cannotTransitionFrom: Array[StringName] = [&"grab", &"jump", &"vault", &"sprint", &"climb", &"rope"]
const mutuallyExclusiveWith: Array[StringName] = [&"target", &"flashlight"]



var filmCamera: Camera3D
var handheld: Node3D
var offset: Vector3

func _init(_player: Player) -> void:
    super._init(_player)
    behaviorName = &"film_camera"

func player_ready() -> void:
    filmCamera = p.get_node("%Handheld/FilmCamera")
    handheld = p.get_node("%Handheld")
    offset = filmCamera.position

func can_act() -> bool:
    return !active && pb.none(cannotTransitionFrom)

func start_action() -> void:
    if active: return
    active = true
    filmCamera.show()
    filmCamera.process_mode = Node.PROCESS_MODE_INHERIT
    pb.stop(mutuallyExclusiveWith)
    filmCamera.make_current()

func process_action(_delta: float) -> void:
    var rotationSpeed = -GameSettings.CameraSensitivity
    var nextCameraBasis: Basis = filmCamera.basis.rotated(filmCamera.basis.x, p.lookDir.y * rotationSpeed)
    nextCameraBasis = nextCameraBasis.rotated(Vector3.UP, p.lookDir.x * rotationSpeed)
    if nextCameraBasis.z.dot(handheld.basis.z) > 0.0:
        filmCamera.basis = nextCameraBasis
    if (InputManager.mouseCaptured):
        p.lookDir = Vector2.ZERO

func stop_action() -> void:
    if !active: return
    active = false
    filmCamera.hide()
    filmCamera.process_mode = Node.PROCESS_MODE_DISABLED
    
    p.camera.make_current()

func take_photo() -> void:
    if !active: return

func on_action_switched(_nextAction: Player.PlayerAction) -> void:
    if _nextAction != Player.PlayerAction.FILM_CAMERA || active:
        stop_action()
    elif can_act():
        start_action()
