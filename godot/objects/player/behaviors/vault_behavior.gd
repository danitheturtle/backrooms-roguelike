class_name VaultBehavior
extends PlayerBehavior

## player jump height
const PLAYER_JUMP_HEIGHT: float = 3.0 * Const.VOXEL
## cast from above and in front of player
const LEDGE_CAST_START_POS: Vector3 = Vector3(0.0,2.0,-0.65)
## cast to just below step height
const LEDGE_CAST_END_POS: Vector3 = Vector3(0.0,0.20,-0.65)
const LEDGE_CAST_MID_POS: Vector3 = LEDGE_CAST_START_POS + (LEDGE_CAST_END_POS - LEDGE_CAST_START_POS) * 0.5
var LEDGE_CAST_LENGTH: float = (LEDGE_CAST_END_POS - LEDGE_CAST_START_POS).length()
## cast from step height
const STAIR_CAST_START_POS: Vector3 = Vector3(0.0, 0.25, -0.5)
## cast to floor
const STAIR_CAST_END_POS: Vector3 = Vector3(0.0,Const.MARGIN,-0.5)

const cannotTransitionFrom: Array[StringName] = [&"crouch", &"crawl", &"film_camera", &"grab", &"drag"]
const mutuallyExclusiveWith: Array[StringName] = [&"sprint", &"climb"]

enum VaultMovementQueryResult { VALID, CROUCH, SQUEEZE, JUMP, INVALID }

var ledgePoint: Vector3
var unhandledInput: bool

func _init(_player: Player) -> void:
    super._init(_player)
    behaviorName = &"vault"

func reinit() -> void:
    active = false
    unhandledInput = false
    ledgePoint = Vector3.ZERO

func can_act() -> bool:
    if !active && pb.none(cannotTransitionFrom):
        return !pb.squeeze.active || pb.shimmy.active
    else:
        return false

func start_action():
    if active || unhandledInput: return
    active = true
    pb.stop(mutuallyExclusiveWith)
    # vaulting takes over velocity
    p.velocity = Vector3.ZERO
    var destination = ledgePoint
    var start = p.global_position
    var mid = start.lerp(destination, 0.5) + Vector3(0.0, 0.5, 0.0)
    var tween = p.create_tween()
    tween.set_ease(Tween.EASE_IN_OUT)
    tween.set_trans(Tween.TRANS_SINE)
    tween.tween_method(bezier_move.bind(start, mid, destination + Vector3(0.0, Const.MARGIN, 0.0)), 0.0, 1.0, p.VAULT_DURATION)
    tween.tween_callback(stop_action)
    p.behavior_started.emit(behaviorName)

func process_action(_delta: float) -> void:
    if !active && unhandledInput:
        # cancel vault if air movement cancelled
        var testResult: VaultMovementQueryResult = vault_movement_query()
        # if invalid, don't consume input
        if testResult == VaultMovementQueryResult.INVALID: return
        unhandledInput = false
        if testResult == VaultMovementQueryResult.JUMP: return
        # only consume input if vault is going to happen
        pb.jump.unhandledInput = false
        start_action()
        if testResult == VaultMovementQueryResult.SQUEEZE:
            pb.squeeze.start_action()
        if testResult == VaultMovementQueryResult.CROUCH:
            pb.crouch.tryStandAfterCrouching = false
            pb.crouch.start_action()

## A series of shape and ray casts at the calculated destination to determine if player can vault. Expensive worst case
func vault_movement_query() -> VaultMovementQueryResult:
    # if player is moving away from forward direction, never vault
    if p.moveDir.y > 0.0:
        return VaultMovementQueryResult.INVALID
    var spaceState = p.get_world_3d().direct_space_state
    # cast from middle first to detect chest-height wall holes
    var ledgePointRayQuery: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
        p.to_global(LEDGE_CAST_MID_POS),
        p.to_global(LEDGE_CAST_END_POS),
        0b00000000000000001101
    )
    ledgePointRayQuery.hit_back_faces = false
    var ledgePointRayQueryResult := spaceState.intersect_ray(ledgePointRayQuery)
    # if nothing found from mid pos, cast again using full ray height
    if ledgePointRayQueryResult.is_empty():
        ledgePointRayQuery.from = p.to_global(LEDGE_CAST_START_POS)
        ledgePointRayQueryResult = spaceState.intersect_ray(ledgePointRayQuery)
    # make sure raycast has hit static geometry at a valid angle for floors ( > 40 deg)
    if ledgePointRayQueryResult.is_empty() || ledgePointRayQueryResult.normal.dot(Vector3.UP) < 0.66 || ledgePointRayQueryResult.collider is RigidBody3D:
        return VaultMovementQueryResult.INVALID
    ledgePoint = ledgePointRayQueryResult.position
    # check for stairstep / ramp at ledge point and update the y value if found
    var rampedLedgeRayQuery: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
        ledgePoint + p.global_basis * STAIR_CAST_START_POS,
        ledgePoint + p.global_basis * STAIR_CAST_END_POS,
        0b00000000000000001101
    )
    rampedLedgeRayQuery.hit_back_faces = false
    var rampedLedgeRayQueryResult := spaceState.intersect_ray(rampedLedgeRayQuery)
    if !rampedLedgeRayQueryResult.is_empty():
        ledgePoint = Vector3(ledgePoint.x, rampedLedgeRayQueryResult.position.y, ledgePoint.z)
    # raycast up from ledge point to determine if there's a ceiling
    var ceilingRayQuery: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
        ledgePoint + Vector3(0.0,Const.MARGIN,0.0),
        ledgePoint + Vector3(0.0, p.standingHeight + Const.MARGIN, 0.0),
        0b00000000000000001111
    )
    ceilingRayQuery.hit_back_faces = false
    var ceilingRayQueryResult := spaceState.intersect_ray(ceilingRayQuery)
    # reusable shape query object
    var vaultShapeQuery: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
    vaultShapeQuery.collision_mask = 0b00000000000000001111
    vaultShapeQuery.shape = p.roomForStateChangeShape
    # if player can stand at full height at target position
    if ceilingRayQueryResult.is_empty():
        # if player can jump onto ledge, let jump take over behavior
        if pb.jump.onFloorLastFrame && PLAYER_JUMP_HEIGHT >= ledgePoint.y - p.global_position.y:
            return VaultMovementQueryResult.JUMP
        # do a more expensive shape query to ensure player can stand at destination
        vaultShapeQuery.transform = Transform3D(Basis.IDENTITY, get_origin_for_query_shape(ledgePoint, vaultShapeQuery.shape))
        var standingVaultQueryResult := spaceState.get_rest_info(vaultShapeQuery)
        if standingVaultQueryResult.is_empty():
            return VaultMovementQueryResult.VALID
        else:
            # shape cast again to see if the player can squeeze at the location
            vaultShapeQuery.shape.radius = p.SQUEEZE_RADIUS
            vaultShapeQuery.transform.origin = get_origin_for_query_shape(ledgePoint, vaultShapeQuery.shape)
            var squeezeVaultQueryResult := spaceState.get_rest_info(vaultShapeQuery)
            if squeezeVaultQueryResult.is_empty():
                vaultShapeQuery.shape.radius = p.standingRadius
                return VaultMovementQueryResult.SQUEEZE
            else:
                # check for vault into ledge shimmy
                var collisionNormalDotUp = squeezeVaultQueryResult.normal.dot(Vector3.UP)
                # the wall face of a ledge should be verticalish
                if collisionNormalDotUp < -0.25 || collisionNormalDotUp > 0.25:
                    return VaultMovementQueryResult.INVALID
                # offset collision check from detected wall so that a squeezing player wouldn't be colliding
                var radiusOffsetFromCollision: Vector3 = squeezeVaultQueryResult.point + squeezeVaultQueryResult.normal * (p.SQUEEZE_RADIUS + Const.MARGIN)
                vaultShapeQuery.transform.origin = Vector3(radiusOffsetFromCollision.x,vaultShapeQuery.transform.origin.y,radiusOffsetFromCollision.z)
                # then query again with the new origin
                var shimmyQueryResult := spaceState.get_rest_info(vaultShapeQuery)
                vaultShapeQuery.shape.radius = p.standingRadius
                # if adjusting for a shimmy caused the location to be valid, check for large enough ledge
                if shimmyQueryResult.is_empty():
                    ledgePoint = Vector3(radiusOffsetFromCollision.x, ledgePoint.y, radiusOffsetFromCollision.z)
                    # ledge size is 0.15 units
                    var rayOffsetFromCollision: Vector3 = squeezeVaultQueryResult.point + squeezeVaultQueryResult.normal * (Const.LEDGE_WIDTH - Const.MARGIN)
                    var rayCenterPos: Vector3 = Vector3(rayOffsetFromCollision.x, ledgePoint.y, rayOffsetFromCollision.z)
                    var ledgeRayQuery: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
                        rayCenterPos + Vector3.UP*0.1,
                        rayCenterPos - Vector3.UP*0.1,
                        0b00000000000000001011
                    )
                    ledgeRayQuery.hit_back_faces = false
                    var ledgeRayQueryResult := spaceState.intersect_ray(ledgeRayQuery)
                    if !ledgeRayQueryResult.is_empty() && ledgeRayQueryResult.normal.dot(Vector3.UP) > 0.66:
                        return VaultMovementQueryResult.SQUEEZE
    # else player needs to crouch to have a chance at fitting
    else:
        vaultShapeQuery.shape.height = p.CROUCH_HEIGHT
        vaultShapeQuery.transform.origin = get_origin_for_query_shape(ledgePoint, vaultShapeQuery.shape)
        var crouchVaultQueryResult := spaceState.get_rest_info(vaultShapeQuery)
        if crouchVaultQueryResult.is_empty():
            vaultShapeQuery.shape.height = p.standingHeight
            return VaultMovementQueryResult.CROUCH
        # move origin to one side or the other if ledge point is too close to a wall. lets player vault into small holes with low input accuracy
        else:
            # adjust origin of query away from detected wall
            var nextOrigin: Vector3 = crouchVaultQueryResult.point + (crouchVaultQueryResult.normal * (vaultShapeQuery.shape.radius + Const.MARGIN))
            ledgePoint = Vector3(nextOrigin.x, ledgePoint.y, nextOrigin.z)
            vaultShapeQuery.transform.origin = ledgePoint + Vector3(0.0, (vaultShapeQuery.shape.height / 2.0) + Const.MARGIN, 0.0)
            crouchVaultQueryResult = spaceState.get_rest_info(vaultShapeQuery)
            if crouchVaultQueryResult.is_empty():
                vaultShapeQuery.shape.height = p.standingHeight
                return VaultMovementQueryResult.CROUCH
    return VaultMovementQueryResult.INVALID

func get_origin_for_query_shape(_point, _shape) -> Vector3:
    return _point + Vector3(0.0, (_shape.height / 2.0) + Const.MARGIN, 0.0)

func bezier_move(t: float, start: Vector3, mid: Vector3, end: Vector3):
    var pA = start.lerp(mid, t)
    var pB = mid.lerp(end, t)
    p.global_position = pA.lerp(pB, t)
