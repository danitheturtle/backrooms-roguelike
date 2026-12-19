class_name FilmCameraBehavior
extends PlayerBehavior

const PAN_SPEED: float = 1.0

const cannotTransitionFrom: Array[StringName] = [&"grab", &"jump", &"vault", &"sprint", &"climb", &"rope"]
const mutuallyExclusiveWith: Array[StringName] = [&"target", &"flashlight"]

const lensOffset: Vector3 = Vector3(0.0,-0.05,0.0)

var filmCameraRef: Camera3D
var initialPosition: Vector3
var activeLens: Lens
var storedCameraPos: Vector3

var angularDamping: float:
    get: return p.PHOTOGRAPHY_CAMERA_DAMPING * filmCameraRef.fov * 0.01

func _init(_player: Player) -> void:
    super._init(_player)
    behaviorName = &"film_camera"

func player_ready() -> void:
    filmCameraRef = MenuManager.overlayMenu.filmCameraOverlay.filmCameraRef
    filmCameraRef.global_transform = p.camera.global_transform
    # default lens for now
    activeLens = Lens.new()
    filmCameraRef.fov = activeLens.fovMin + (activeLens.fovMax - activeLens.fovMin) * 0.5

func can_act() -> bool:
    return !active && pb.none(cannotTransitionFrom)

func start_action() -> void:
    if active: return
    active = true
    storedCameraPos = p.camera.position
    p.camera.clear_current()
    filmCameraRef.show()
    filmCameraRef.make_current()
    filmCameraRef.process_mode = Node.PROCESS_MODE_INHERIT
    pb.stop(mutuallyExclusiveWith)
    SignalBus.goto_overlay_menu.emit(Const.OverlayType.FILM_CAMERA)

func process_action(_delta: float) -> void:
    if !active: return
    if !pb.sprint.active:
        # pan camera. check final location for empty space. only move an arm's radius from the player
        var nextVelocity: Vector3 = (p.camera.global_basis.x * p.moveDir.x + p.camera.global_basis.y * -p.moveDir.y).limit_length() * PAN_SPEED
        #print(nextVelocity)
        var verticalVelocityComponent: Vector3 = Vector3.UP * nextVelocity.dot(Vector3.UP)
        var horizontalVelocityComponent: Vector3 = nextVelocity - verticalVelocityComponent
        p.camera.position += verticalVelocityComponent * _delta
        p.velocity += horizontalVelocityComponent
    # copy transform to the overlay camera
    filmCameraRef.global_transform = p.camera.global_transform

func stop_action() -> void:
    if !active: return
    active = false
    p.camera.position = storedCameraPos
    p.camera.make_current()
    filmCameraRef.hide()
    filmCameraRef.process_mode = Node.PROCESS_MODE_DISABLED
    SignalBus.goto_overlay_menu.emit(Const.OverlayType.ACTION_WHEEL)

func zoom_in() -> void:
    var step: float = 1.0 if pb.sprint.active else 3.0
    if filmCameraRef.fov - step >= activeLens.fovMin:
        filmCameraRef.fov -= step
    else:
        filmCameraRef.fov = activeLens.fovMin

func zoom_out() -> void:
    var step: float = 1.0 if pb.sprint.active else 3.0
    if filmCameraRef.fov + step <= activeLens.fovMax:
        filmCameraRef.fov += step
    else:
        filmCameraRef.fov = activeLens.fovMax

func take_photo() -> void:
    if !active: return

func on_action_switched(_nextAction: Player.PlayerAction) -> void:
    if _nextAction != Player.PlayerAction.FILM_CAMERA || active:
        stop_action()
    elif can_act():
        start_action()

class Lens:
    var aperture: float = 4.0
    var fovMin: float = 20.0
    var fovMax: float = 65.0
    func _init(_aperture: float = 4.0, _fovMin: float = 20.0, _fovMax: float = 65.0) -> void:
        aperture = _aperture
        fovMin = _fovMin
        fovMax = _fovMax
