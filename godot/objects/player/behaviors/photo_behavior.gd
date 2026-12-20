class_name PhotoBehavior
extends PlayerBehavior

const PAN_SPEED: float = 1.0

const cannotTransitionFrom: Array[StringName] = [&"grab", &"jump", &"vault", &"sprint", &"climb", &"rope"]
const mutuallyExclusiveWith: Array[StringName] = [&"target", &"flashlight"]

const lensOffset: Vector3 = Vector3(0.0,-0.05,0.0)

var activeCamera: PhotoCamera
var initialPosition: Vector3
var activeLens: Lens
var storedCameraPos: Vector3
var cameraShape: Shape3D

var angularDamping: float:
    get: return p.PHOTOGRAPHY_CAMERA_DAMPING * activeCamera.fov * 0.01

func _init(_player: Player) -> void:
    super._init(_player)
    behaviorName = &"photo"
    cameraShape = SphereShape3D.new()
    cameraShape.radius = 0.05

func player_ready() -> void:
    activeCamera = MenuManager.overlayMenu.filmCameraOverlay.filmCameraRef
    activeCamera.global_transform = p.camera.global_transform
    activeLens = activeCamera.lens

func can_act() -> bool:
    return !active && pb.none(cannotTransitionFrom)

func start_action() -> void:
    if active: return
    active = true
    storedCameraPos = p.camera.position
    p.camera.clear_current()
    activeCamera.show()
    activeCamera.make_current()
    activeCamera.process_mode = Node.PROCESS_MODE_INHERIT
    pb.stop(mutuallyExclusiveWith)
    p.behavior_started.emit(behaviorName)
    SignalBus.goto_overlay_menu.emit(Const.OverlayType.FILM_CAMERA)

func process_action(_delta: float) -> void:
    if !active: return
    if !pb.sprint.active:
        var nextVelocity: Vector3 = (p.camera.global_basis.x * p.moveDir.x + p.camera.global_basis.y * -p.moveDir.y).limit_length() * PAN_SPEED
        var verticalVelocityComponent: Vector3 = Vector3.UP * nextVelocity.dot(Vector3.UP)
        var horizontalVelocityComponent: Vector3 = nextVelocity - verticalVelocityComponent
        var nextCameraPosition = p.camera.position + verticalVelocityComponent * _delta
        var radiusOffset: Vector3 = Vector3(0.0,cameraShape.radius, 0.0)
        # if camera is above player head, use spring arm
        if nextCameraPosition.y > p.playerShape.height:
            var spaceState := p.get_world_3d().direct_space_state
            var nextPositionRayQuery := PhysicsRayQueryParameters3D.create(
                p.global_position + Vector3(0.0, p.playerShape.height, 0.0),
                nextCameraPosition + radiusOffset,
                0b00000000000011001111
            )
            var nextPositionRayQueryResult := spaceState.intersect_ray(nextPositionRayQuery)
            if nextPositionRayQueryResult.is_empty():
                p.camera.position = nextCameraPosition
            else:
                p.camera.position = Vector3(nextCameraPosition.x, nextPositionRayQueryResult.position.y - cameraShape.radius, nextCameraPosition.z)
        elif nextCameraPosition.y > cameraShape.radius:
            p.camera.position = nextCameraPosition
        p.velocity += horizontalVelocityComponent
    # copy transform to the overlay camera
    activeCamera.global_position = p.camera.global_position + lensOffset
    activeCamera.global_basis = p.camera.global_basis

func stop_action() -> void:
    if !active: return
    active = false
    p.camera.position = storedCameraPos
    p.camera.make_current()
    activeCamera.hide()
    activeCamera.process_mode = Node.PROCESS_MODE_DISABLED
    p.behavior_stopped.emit(behaviorName)
    SignalBus.goto_overlay_menu.emit(Const.OverlayType.ACTION_WHEEL)

func zoom_in(_step: int) -> void:
    activeCamera.focalLength = activeCamera.focalLength + _step

func zoom_out(_step: int) -> void:
    activeCamera.focalLength = activeCamera.focalLength - _step

func focus_further(_step: int) -> void:
    activeCamera.focusDistance = activeCamera.focusDistance + _step

func focus_closer(_step: int) -> void:
    activeCamera.focusDistance = activeCamera.focusDistance - _step

func increment_fstop(_step: int) -> void:
    activeCamera.fStopIndex = activeCamera.fStopIndex + _step
    print(activeCamera.fStopIndex)

func decrement_fstop(_step: int) -> void:
    activeCamera.fStopIndex = activeCamera.fStopIndex - _step

func take_photo() -> void:
    if !active: return

func on_action_switched(_nextAction: Player.PlayerAction) -> void:
    if _nextAction != Player.PlayerAction.FILM_CAMERA || active:
        stop_action()
    elif can_act():
        start_action()
