class_name RopeBehavior
extends PlayerBehavior

const RopeRes = preload("res://objects/rope/rope.tscn")
const MAX_TARGET_DIST_FROM_PLAYER: float = Const.HALF_VOXEL

const cannotTransitionFrom: Array[StringName] = [&"climb", &"crawl", &"film_camera", &"drag", &"squeeze", &"vault"]
const mutuallyExclusiveWith: Array[StringName] = [&"flashlight", &"jump", &"crouch"]

var ropeRef: Rope
## player's carried rope ammo
var ammo: float = 20.0
## track the toggle state of adjusting rope length while climbing or just swinging
var ropeExtensionLocked: bool = false

var ammoOnAttach: float
var lengthOnAttach: float
var targetLength: float
var maxLength: float
var minLength: float

func get_active() -> bool:
    return ropeRef != null

func reinit() -> void:
    ropeRef = null
    ropeExtensionLocked = false
    minLength = 0.0
    maxLength = 1.0
    yDiff = 0.0

func can_act() -> bool:
    if (!active && p.adjacentRef is Rope && p.adjacentRef != ropeRef && pb.none(cannotTransitionFrom)):
        if pb.crouch.active && !p.can_shape_change(): return false
        return true
    return false

func start_action() -> void:
    if active: return
    pb.stop(mutuallyExclusiveWith)
    ropeRef = p.adjacentRef
    var harnessPosition: Vector3 = get_harness_position()
    var closestPointIndex: int = ropeRef.get_nearest_control_point(harnessPosition)
    # cut rope at the control point closest to the player. refund ammo excess
    if ropeRef.path.curve.point_count-1 > closestPointIndex:
        for i: int in range(ropeRef.path.curve.point_count-1, closestPointIndex + 1, -1):
            ropeRef.path.curve.remove_point(i)
    ropeRef.remove_excess_shapes()
    ropeRef.lastPoint = harnessPosition
    ropeRef.update_cached_length()
    lengthOnAttach = ropeRef.length
    ammo += ropeRef.storedAmmo - lengthOnAttach
    ammoOnAttach = ammo
    targetLength = lengthOnAttach
    maxLength = lengthOnAttach + ammoOnAttach
    ropeExtensionLocked = false

var pivotArmDotGravity: float = 0.0
var angleFromGravityVector: float = 0.0
var climbAngleValid: bool = false
var yDiff: float = 0.0
func process_action(_delta: float) -> void:
    if !active: return
    if pb.jump.onFloorLastFrame:
        ropeExtensionLocked = false
    ropeRef.lastPoint = get_harness_position()
    var castResult: Dictionary = ropeRef.shapecast_segment(ropeRef.pivotIndex)
    if !castResult.is_empty():
        ropeRef.wrap_around_geometry(castResult, ropeRef.lastIndex)
    else:
        ropeRef.try_unwrap_point(ropeRef.pivotIndex, true)
    ammo = ammoOnAttach - (ropeRef.length - lengthOnAttach)
    var nextPlayerVelocity: Vector3 = Vector3(0.0,p.velocity.y,0.0)
    ## WIP BELOW THIS LINE
    
    pivotArmDotGravity = ropeRef.pivotArmDir.dot(Const.GRAVITY_VECTOR)
    angleFromGravityVector = acos(pivotArmDotGravity)
    
    # 15 deg is ~0.25 radians. scale allowable angle with pivot arm length, with target at 10m and shortest clamped to 5m
    climbAngleValid = angleFromGravityVector < 2.5 / max(5.0, ropeRef.pivotArmLength)
    
    yDiff = ropeRef.pivotPoint.y - p.global_position.y
    
    var velocityFromInput: Vector3 = get_velocity_from_input(_delta)
    nextPlayerVelocity += velocityFromInput
    #Utils.draw_vector("velocityFromInput", ropeRef.lastPoint, velocityFromInput, Color.PINK)
    
    var tangentAcceleration: Vector3 = get_tangent_acceleration(_delta)
    nextPlayerVelocity += tangentAcceleration
    #Utils.draw_vector("tangentAcceleration", ropeRef.lastPoint, tangentAcceleration, Color.ORANGE)
    
    ## WIP ABOVE THIS LINE
    
    var scaledClimbSpeed: float = 0.0
    if !ropeExtensionLocked:
        scaledClimbSpeed = p.CLIMB_SPEED * velocityFromInput.normalized().dot(ropeRef.pivotArmDir)
    
    # update target length based on input speed, clamp to current min/max
    targetLength = clamp(
        targetLength + scaledClimbSpeed * _delta, 
        max(minLength, ropeRef.length - MAX_TARGET_DIST_FROM_PLAYER),
        min(ropeRef.length + MAX_TARGET_DIST_FROM_PLAYER, maxLength)
    )
    
    # keep player at target length of rope
    var speedOnRopeAxis: float = nextPlayerVelocity.dot(ropeRef.pivotArmDir)
    var nextFrameLength = ropeRef.length + speedOnRopeAxis * _delta
    var correctingVelocity: Vector3 = Vector3.ZERO
    if ropeRef.lastPointBelowPivot && !pb.jump.onFloorLastFrame || nextFrameLength >= maxLength:
        correctingVelocity = -ropeRef.pivotArmDir * (nextFrameLength - targetLength) / _delta
    nextPlayerVelocity += correctingVelocity
    
    # directly set final player velocity for this behavior
    p.velocity = nextPlayerVelocity

func stop_action() -> void:
    if !active: return
    reinit()

func can_place_rope() -> bool:
    return p.currentAction == Player.PlayerAction.ROPE && !active && pb.target.active && pb.target.ref.is_in_group(&"anchorable")

func place_new_rope(_anchoredToRef: PhysicsBody3D, _offset: Vector3) -> Rope:
    var newRope: Rope = RopeRes.instantiate()
    newRope.transform.origin = _offset
    newRope.anchoredTo = _anchoredToRef
    _anchoredToRef.add_child(newRope)
    return newRope

func toggle_extension_mode() -> void:
    if pb.jump.onFloorLastFrame: return
    ropeExtensionLocked = !ropeExtensionLocked

## Harness is halfway up player collision shape
func get_harness_position() -> Vector3:
    return p.global_position + Vector3(0.0, p.playerShape.height / 2.0, 0.0)

## get rope climb velocity from player input
func get_velocity_from_input(_delta: float) -> Vector3:
    #var pivotCenterAtLastHeight: Vector3 = Vector3(ropeRef.pivotPoint.x, ropeRef.lastPoint.y, ropeRef.pivotPoint.z)
    var pivotXZComponent: Vector3 = (ropeRef.pivotArmDir - pivotArmDotGravity * Const.GRAVITY_VECTOR)
    var pivotXZLength: float = pivotXZComponent.length()
    var pivotXZNormalized: Vector3 = pivotXZComponent / pivotXZLength
    # normal of plane player is climbing against. 
    var climbingAgainstNormal: Vector3 = pivotXZNormalized
    var moveComponent: Vector3 = Vector3(p.basis.x * p.moveDir.x + p.basis.z * p.moveDir.y).limit_length() * p.CLIMB_SPEED
    var moveComponentNormalized: Vector3 = moveComponent.normalized()
    var spaceState := p.get_world_3d().direct_space_state
    var wallClimbQuery := PhysicsRayQueryParameters3D.create(
        ropeRef.lastPoint,
        ropeRef.lastPoint - pivotXZNormalized * 2.0,
        0b00000000000000001111
    )
    var wallClimbQueryResult := spaceState.intersect_ray(wallClimbQuery)
    if !wallClimbQueryResult.is_empty():
        climbingAgainstNormal = (wallClimbQueryResult.normal - wallClimbQueryResult.normal.dot(Const.GRAVITY_VECTOR) * Const.GRAVITY_VECTOR).normalized()
    # found normal must be within 90 degrees of pivot dir
    var climbingAgainstDotPivotXZ: float = climbingAgainstNormal.dot(pivotXZNormalized)
    var validClimbWall: bool = climbingAgainstDotPivotXZ > 0.01
    var climbingAgainstDotMove: float = climbingAgainstNormal.dot(moveComponentNormalized)
    var ropeDirFullVelocity := (ropeRef.pivotArmDir * p.moveDirLength).limit_length() * p.CLIMB_SPEED
    var ropeDirVelocityComponent = ropeDirFullVelocity * climbingAgainstDotMove
    if wallClimbQueryResult.is_empty():
        ropeDirVelocityComponent = (ropeRef.pivotArmDir * p.moveDir.y).limit_length() * p.CLIMB_SPEED
    var movingTowardsPivot: bool = ropeDirVelocityComponent.dot(ropeRef.pivotArmDir) < 0
    # if length locked or above pivot, move normally at climb speed
    if (ropeExtensionLocked && !pb.jump.onFloorLastFrame) || !ropeRef.lastPointBelowPivot:
        return moveComponent
    else:
        # activate vault if near to pivot and stop climbing up. vault behavior handles the last portion of climbup
        if !pb.vault.active && movingTowardsPivot && yDiff > p.standingHeight * 0.5 && yDiff < pb.vault.LEDGE_CAST_LENGTH:
            pb.vault.unhandledInput = true
        if !pb.jump.onFloorLastFrame:
            if yDiff > p.standingHeight && climbAngleValid && validClimbWall || !movingTowardsPivot:
                return moveComponent * sin(acos(climbingAgainstDotMove)) + ropeDirVelocityComponent
            else:
                return Vector3.ZERO
        else:
            if wallClimbQueryResult.is_empty():
                if pivotXZLength > 0.1 || !movingTowardsPivot:
                    return moveComponent
                else:
                    return moveComponent * sin(acos(climbingAgainstDotMove)) + ropeDirVelocityComponent
            if !validClimbWall:
                return Vector3.ZERO
            else:
                if climbAngleValid:
                    return moveComponent * sin(acos(climbingAgainstDotMove)) + ropeDirVelocityComponent
                else:
                    return moveComponent * sin(acos(climbingAgainstDotMove)) + (pivotXZNormalized * p.moveDirLength).limit_length() * p.CLIMB_SPEED * climbingAgainstDotMove


## get rope climb velocity from player input
#func get_velocity_from_input(_delta: float) -> Vector3:
    #var pivotXZComponent: Vector3 = (ropeRef.pivotArmDir - pivotArmDotGravity * Const.GRAVITY_VECTOR)
    #var pivotXZLength: float = pivotXZComponent.length()
    #var pivotXZNormalized: Vector3 = p.basis.z # use basis for pivot dir if close to center line
    #var atCenterLine: bool = pivotXZLength <= 0.01
    #if !atCenterLine:
        #pivotXZNormalized = pivotXZComponent / pivotXZLength
    ## normal of plane player is climbing against. 
    #var climbingAgainstNormal: Vector3 = pivotXZNormalized
    #var moveComponent: Vector3 = Vector3(p.basis.x * p.moveDir.x + p.basis.z * p.moveDir.y).limit_length() * p.CLIMB_SPEED
    #var moveComponentNormalized: Vector3 = moveComponent.normalized()
    #var spaceState := p.get_world_3d().direct_space_state
    #var wallClimbQuery := PhysicsRayQueryParameters3D.create(
        #ropeRef.lastPoint,
        #ropeRef.lastPoint - pivotXZNormalized * 10.0,
        #0b00000000000000001111
    #)
    #var wallClimbQueryResult := spaceState.intersect_ray(wallClimbQuery)
    #if !wallClimbQueryResult.is_empty():
        #climbingAgainstNormal = (wallClimbQueryResult.normal - wallClimbQueryResult.normal.dot(Const.GRAVITY_VECTOR) * Const.GRAVITY_VECTOR).normalized()
    #var climbingAgainstDotPivotXZ: float = climbingAgainstNormal.dot(pivotXZNormalized)
    #var validClimbWall: bool = climbingAgainstDotPivotXZ > 0.01
    #var climbingAgainstDotMove: float = climbingAgainstNormal.dot(moveComponentNormalized)
    #var ropeDirFullVelocity := (ropeRef.pivotArmDir * p.moveDirLength).limit_length() * p.CLIMB_SPEED
    #var ropeDirVelocityComponent = ropeDirFullVelocity * climbingAgainstDotMove
    #var movingTowardsPivot: bool = ropeDirVelocityComponent.dot(ropeRef.pivotArmDir) < 0
    #
    #
    ## if length locked or above pivot, move normally at climb speed
    #if (ropeExtensionLocked && !pb.jump.onFloorLastFrame) || !ropeRef.lastPointBelowPivot:
        #return moveComponent
    #else:
        ## activate vault if near to pivot and stop climbing up. vault behavior handles the last portion of climbup
        #if !pb.vault.active && movingTowardsPivot && yDiff > p.standingHeight * 0.5 && yDiff < pb.vault.LEDGE_CAST_LENGTH:
            #pb.vault.unhandledInput = true
        #
        #if !pb.jump.onFloorLastFrame:
            #if yDiff > p.standingHeight && climbAngleValid && validClimbWall || !movingTowardsPivot:
                #return moveComponent * sin(acos(climbingAgainstDotMove)) + ropeDirVelocityComponent
            #else:
                #return Vector3.ZERO
        #else:
            #var floorMoveWallQuery := PhysicsRayQueryParameters3D.create(
                #ropeRef.lastPoint + moveComponentNormalized * p.standingRadius,
                #ropeRef.lastPoint + moveComponentNormalized * (p.standingRadius + p.CLIMB_SPEED * p.moveDirLength * _delta),
                #0b00000000000000001111
            #)
            #var floorMoveWallQueryResult := spaceState.intersect_ray(floorMoveWallQuery)
            #if floorMoveWallQueryResult.is_empty():
                #if pivotXZLength > 0.1 || !movingTowardsPivot:
                    #return moveComponent
                #else:
                    #return moveComponent * sin(acos(climbingAgainstDotMove)) + ropeDirVelocityComponent
            #else:
                #climbingAgainstNormal = (floorMoveWallQueryResult.normal - floorMoveWallQueryResult.normal.dot(Const.GRAVITY_VECTOR) * Const.GRAVITY_VECTOR).normalized()
            #climbingAgainstDotPivotXZ = climbingAgainstNormal.dot(pivotXZNormalized)
            #validClimbWall = climbingAgainstDotPivotXZ > 0.01
            #if !validClimbWall:
                #return Vector3.ZERO
            #else:
                #if climbAngleValid:
                    #return moveComponent * sin(acos(climbingAgainstDotMove)) + ropeDirVelocityComponent
                #else:
                    #return moveComponent * sin(acos(climbingAgainstDotMove)) + (pivotXZNormalized * p.moveDirLength).limit_length() * p.CLIMB_SPEED * climbingAgainstDotMove


## Tangent acceleration that acts as a centering force while the player is below the pivot
func get_tangent_acceleration(_delta: float) -> Vector3:
    var tangentAcceleration: Vector3 = Vector3.ZERO
    if ropeRef.lastPointBelowPivot && !pb.jump.onFloorLastFrame:
        var tangentDir = ropeRef.pivotArmDir.rotated(Const.GRAVITY_VECTOR.cross(ropeRef.pivotArmDir).normalized(), deg_to_rad(-90))
        tangentAcceleration = tangentDir * Const.GRAVITY * sin(angleFromGravityVector) * _delta * p.ROPE_TANGENT_GRAVITY_MULTIPLIER * ropeRef.pivotArmLength
    return tangentAcceleration
