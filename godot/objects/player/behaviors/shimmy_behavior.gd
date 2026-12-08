class_name ShimmyBehavior
extends PlayerBehavior

const WALL_STICK_FORCE: float = 60.0
const MARGIN: float = 0.01

var canUnsqueeze: bool = false

func _init(_player: Player) -> void:
    super._init(_player)
    behaviorName = &"shimmy"

func process_action(_delta: float) -> void:
    # shimmy is a sub-behavior of squeeze. only active while squeeze is active
    if !pb.squeeze.active: return
    # ensure player is on ledge
    var ledgeCheckResult: Dictionary = check_for_ledge()
    if ledgeCheckResult.is_empty():
        if active:
            if canUnsqueeze:
                pb.squeeze.stop_action()
            else:
                stop_action()
    else:
        if !active:
            start_action()
        var speedNormalToWall: float = p.velocity.dot(ledgeCheckResult.normal)
        # apply force keeping them against the wall
        p.velocity += -ledgeCheckResult.normal * _delta * WALL_STICK_FORCE
        # cancel player velocity that would make them fall off if they are on a ledge
        if speedNormalToWall < 0.0: return
        var velocityAwayFromWall: Vector3 = -speedNormalToWall * ledgeCheckResult.normal
        p.velocity += velocityAwayFromWall

func check_for_ledge() -> Dictionary:
    canUnsqueeze = false
    # Shape query to detect wall
    var spaceState = p.get_world_3d().direct_space_state
    var shimmyShapeQuery: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
    shimmyShapeQuery.collision_mask = 0b00000000000000001111
    shimmyShapeQuery.shape = p.roomForStateChangeShape
    shimmyShapeQuery.transform = Transform3D(Basis.IDENTITY, p.global_position + Vector3(0.0,shimmyShapeQuery.shape.height / 2.0, 0.0))
    var shimmyShapeQueryResult := spaceState.get_rest_info(shimmyShapeQuery)
    if shimmyShapeQueryResult.is_empty(): return {}
    
    # early out check for opposite wall
    var oppositeWallPointQuery: PhysicsPointQueryParameters3D = PhysicsPointQueryParameters3D.new()
    oppositeWallPointQuery.position = shimmyShapeQueryResult.point + shimmyShapeQueryResult.normal * p.standingRadius * 2.0
    oppositeWallPointQuery.collision_mask = 0b00000000000000001111
    var oppositeWallPointQueryResult := spaceState.intersect_point(oppositeWallPointQuery)
    if !oppositeWallPointQueryResult.is_empty(): return {}
    
    # raycast at ledge width to ensure there's a floor
    var edgeOffsetFromWall: Vector3 = shimmyShapeQueryResult.point + shimmyShapeQueryResult.normal * (Const.LEDGE_WIDTH - MARGIN)
    var ledgeRayQuery: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
        Vector3(edgeOffsetFromWall.x, p.global_position.y + 0.1, edgeOffsetFromWall.z),
        Vector3(edgeOffsetFromWall.x, p.global_position.y - 0.1, edgeOffsetFromWall.z),
        0b00000000000000001101
    )
    ledgeRayQuery.hit_back_faces = false
    var ledgeRayQueryResult := spaceState.intersect_ray(ledgeRayQuery)
    if ledgeRayQueryResult.is_empty(): return {}
    
    # then check a point below the ledge and opposite the shimmy wall for empty space
    var fallPointQuery: PhysicsPointQueryParameters3D = PhysicsPointQueryParameters3D.new()
    var emptySpaceOffsetFromWall: Vector3 = shimmyShapeQueryResult.point + shimmyShapeQueryResult.normal * (Const.LEDGE_WIDTH + MARGIN)
    fallPointQuery.position = Vector3(emptySpaceOffsetFromWall.x, p.global_position.y - Const.QUARTER_VOXEL, emptySpaceOffsetFromWall.z)
    fallPointQuery.collision_mask = 0b00000000000000001111
    var fallPointQueryResult := spaceState.intersect_point(fallPointQuery)
    if !fallPointQueryResult.is_empty():
        canUnsqueeze = true
        return {}
    
    # return the collision data that gets used for velocity adjustments
    return shimmyShapeQueryResult
