class_name FilmCameraBehavior
extends PlayerBehavior

const cannotTransitionFrom: Array[StringName] = [&"grab", &"jump", &"vault", &"sprint", &"climb", &"rope"]
const mutuallyExclusiveWith: Array[StringName] = [&"target", &"flashlight"]

const lensOffset: Vector3 = Vector3(0.0,-0.05,0.0)

var overlayFilmCamera: Camera3D
var initialPosition: Vector3

func _init(_player: Player) -> void:
    super._init(_player)
    behaviorName = &"film_camera"

func player_ready() -> void:
    overlayFilmCamera = MenuManager.overlayMenu.filmCameraOverlay.filmCameraRef
    overlayFilmCamera.global_transform = p.camera.global_transform

func can_act() -> bool:
    return !active && pb.none(cannotTransitionFrom)

func start_action() -> void:
    if active: return
    active = true
    p.camera.clear_current()
    overlayFilmCamera.show()
    overlayFilmCamera.make_current()
    overlayFilmCamera.process_mode = Node.PROCESS_MODE_INHERIT
    pb.stop(mutuallyExclusiveWith)
    SignalBus.goto_overlay_menu.emit(Const.OverlayType.FILM_CAMERA)

func process_action(_delta: float) -> void:
    var cameraVelocity = -GameSettings.CameraSensitivity * p.PHOTOGRAPHY_CAMERA_DAMPING
    if (p.lookDir.y < 0 && p.camera.rotation_degrees.x < 85) || (p.lookDir.y > 0 && p.camera.rotation_degrees.x > -85):
        p.camera.rotate_x(p.lookDir.y * cameraVelocity)
    p.rotate_y(p.lookDir.x * cameraVelocity)
    if (InputManager.mouseCaptured):
        p.lookDir = Vector2.ZERO
    # copy transform to the overlay camera
    overlayFilmCamera.global_transform = p.camera.global_transform

func stop_action() -> void:
    if !active: return
    active = false
    p.camera.make_current()
    overlayFilmCamera.hide()
    overlayFilmCamera.process_mode = Node.PROCESS_MODE_DISABLED
    SignalBus.goto_overlay_menu.emit(Const.OverlayType.ACTION_WHEEL)

func take_photo() -> void:
    if !active: return

func on_action_switched(_nextAction: Player.PlayerAction) -> void:
    if _nextAction != Player.PlayerAction.FILM_CAMERA || active:
        stop_action()
    elif can_act():
        start_action()
