class_name VaultBehavior
extends PlayerBehavior

const cannotTransitionFrom: Array[StringName] = [&"crouch", &"crawl", &"climb", &"squeeze", &"film_camera", &"grab", &"drag"]
const mutuallyExclusiveWith: Array[StringName] = [&"sprint", &"flashlight"]

enum VaultMovementQueryResult { VALID, CROUCH, SQUEEZE, INVALID }

var vaultRayCast: RayCast3D
var ledgePoint: Vector3
var unhandledInput: bool

func player_ready() -> void:
    vaultRayCast = p.get_node("VaultSolverRayCast")

func reinit() -> void:
    active = false
    unhandledInput = false
    ledgePoint = Vector3.ZERO

func can_act() -> bool:
    return !active && pb.none(cannotTransitionFrom)

func start_action():
    if active || unhandledInput: return
    active = true
    pb.stop(mutuallyExclusiveWith)
    # vaulting takes over velocity
    p.velocity = Vector3.ZERO
    var destination = ledgePoint - p.global_transform.basis.z * 0.1
    var start = p.global_position
    var mid = start.lerp(destination, 0.5) + Vector3(0.0, 0.5, 0.0)
    var tween = p.create_tween()
    tween.set_ease(Tween.EASE_IN_OUT)
    tween.set_trans(Tween.TRANS_SINE)
    tween.tween_method(bezier_move.bind(start, mid, destination + Vector3(0.0, 0.05, 0.0)), 0.0, 1.0, p.VAULT_DURATION)
    tween.tween_callback(stop_action)

func process_action(_delta: float) -> void:
    if !active && unhandledInput:
        var testResult: VaultMovementQueryResult = vault_movement_query()
        if testResult == VaultMovementQueryResult.INVALID: return
        # only consume input if vault is going to happen
        unhandledInput = false
        pb.jump.unhandledInput = false
        start_action()
        if testResult == VaultMovementQueryResult.SQUEEZE:
            pb.squeeze.start_action()
        if testResult == VaultMovementQueryResult.CROUCH:
            pb.crouch.tryStandAfterCrouching = false
            pb.crouch.start_action()

## A series of shape and ray casts at the calculated destination to determine if player can vault. Expensive worst case
func vault_movement_query() -> VaultMovementQueryResult:
    vaultRayCast.force_raycast_update()
    if !vaultRayCast.is_colliding(): return VaultMovementQueryResult.INVALID
    # make sure raycast has hit static geometry
    var raycastCollidedWith = vaultRayCast.get_collider()
    if raycastCollidedWith is RigidBody3D: return VaultMovementQueryResult.INVALID
    # test a player move to the ledge point
    ledgePoint = vaultRayCast.get_collision_point()
    var spaceState = p.get_world_3d().direct_space_state
    var vaultQuery: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
    vaultQuery.collision_mask = 0b00000000000000001111
    vaultQuery.shape = p.roomForStateChangeShape
    vaultQuery.transform = Transform3D(Basis.IDENTITY, get_origin_for_query_shape(ledgePoint, vaultQuery.shape))
    var standingVaultQueryResult := spaceState.get_rest_info(vaultQuery)
    if standingVaultQueryResult.is_empty():
        return VaultMovementQueryResult.VALID
    else:
        vaultQuery.shape.height = p.CROUCH_HEIGHT
        vaultQuery.transform.origin = get_origin_for_query_shape(ledgePoint, vaultQuery.shape)
        var crouchVaultQueryResult := spaceState.get_rest_info(vaultQuery)
        vaultQuery.shape.height = p.standingHeight
        if crouchVaultQueryResult.is_empty():
            return VaultMovementQueryResult.CROUCH
        else:
            vaultQuery.shape.radius = p.SQUEEZE_RADIUS
            vaultQuery.transform.origin = get_origin_for_query_shape(ledgePoint, vaultQuery.shape)
            var squeezeVaultQueryResult := spaceState.get_rest_info(vaultQuery)
            if squeezeVaultQueryResult.is_empty():
                vaultQuery.shape.radius = p.standingRadius
                return VaultMovementQueryResult.SQUEEZE
            else:
                var radiusOffsetFromCollision: Vector3 = squeezeVaultQueryResult.point + squeezeVaultQueryResult.normal * (p.SQUEEZE_RADIUS + 0.01)
                vaultQuery.transform.origin = Vector3(radiusOffsetFromCollision.x,vaultQuery.transform.origin.y,radiusOffsetFromCollision.z)
                var ledgeVaultQueryResult := spaceState.get_rest_info(vaultQuery)
                vaultQuery.shape.radius = p.standingRadius
                if ledgeVaultQueryResult.is_empty():
                    # ledge size is 0.15 units
                    ledgePoint = Vector3(radiusOffsetFromCollision.x, ledgePoint.y, radiusOffsetFromCollision.z)
                    # raycast straight down to make sure the ledge is big enough for a ledge squeeze
                    var rayOffsetFromCollision: Vector3 = squeezeVaultQueryResult.point + squeezeVaultQueryResult.normal * 0.14
                    var rayCenterPos: Vector3 = Vector3(rayOffsetFromCollision.x, ledgePoint.y, rayOffsetFromCollision.z)
                    var ledgeQuery: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
                        rayCenterPos + Vector3.UP*0.1,
                        rayCenterPos - Vector3.UP*0.1,
                        0b00000000000000001111
                    )
                    var ledgeQueryResult := spaceState.intersect_ray(ledgeQuery)
                    if !ledgeQueryResult.is_empty() && ledgeQueryResult.normal.dot(Vector3.UP) > 0.8:
                        return VaultMovementQueryResult.SQUEEZE
    return VaultMovementQueryResult.INVALID

func get_origin_for_query_shape(_point, _shape) -> Vector3:
    return _point + Vector3(0.0, (_shape.height / 2.0) + 0.01, 0.0)

func bezier_move(t: float, start: Vector3, mid: Vector3, end: Vector3):
    var pA = start.lerp(mid, t)
    var pB = mid.lerp(end, t)
    p.global_position = pA.lerp(pB, t)
