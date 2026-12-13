class_name RopeBehavior
extends PlayerBehavior

const RopeRes = preload("res://objects/rope/rope.tscn")
const MAX_TARGET_DIST_FROM_PLAYER: float = Const.HALF_VOXEL

const cannotTransitionFrom: Array[StringName] = [&"climb", &"crawl", &"film_camera", &"drag", &"squeeze", &"vault"]
const mutuallyExclusiveWith: Array[StringName] = [&"jump", &"crouch"]

var ropeRef: Rope
## player's carried rope ammo
var ammo: float = 0.0
## track the toggle state of adjusting rope length while climbing or just swinging
var ropeExtensionLocked: bool = false

var ammoOnAttach: float
var lengthOnAttach: float
var targetLength: float
var maxLength: float
var minLength: float
var previousPlayerAction: Player.PlayerAction

func get_active() -> bool:
    return ropeRef != null

func _init(_player: Player) -> void:
    super._init(_player)
    behaviorName = &"rope"

func reinit() -> void:
    ropeRef = null
    ropeExtensionLocked = false
    minLength = 0.0
    maxLength = 1.0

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
    previousPlayerAction = p.currentAction
    if p.currentAction != Player.PlayerAction.ROPE:
        p.action_switched.emit(Player.PlayerAction.ROPE)
    p.behavior_started.emit(behaviorName)

var angleFromGravityVector: float
var nextMoveSpeed: float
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
    
    angleFromGravityVector = acos(ropeRef.pivotArmDir.dot(Const.GRAVITY_VECTOR))
    nextMoveSpeed = pb.move.get_current_move_speed()
    
    var velocityFromInput: Vector3 = get_velocity_from_input(_delta)
    nextPlayerVelocity += velocityFromInput
    #Utils.draw_vector("velocityFromInput", ropeRef.lastPoint, velocityFromInput, Color.PINK)
    
    var tangentAcceleration: Vector3 = get_tangent_acceleration(_delta)
    nextPlayerVelocity += tangentAcceleration
    #Utils.draw_vector("tangentAcceleration", ropeRef.lastPoint, tangentAcceleration, Color.ORANGE)
    
    ## WIP ABOVE THIS LINE
    
    var scaledClimbSpeed: float = 0.0
    if !ropeExtensionLocked:
        scaledClimbSpeed = nextMoveSpeed * velocityFromInput.normalized().dot(ropeRef.pivotArmDir)
    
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
    if nextPlayerVelocity.y > Const.GRAVITY + nextMoveSpeed:
        nextPlayerVelocity.y = Const.GRAVITY + nextMoveSpeed
    # directly set final player velocity for this behavior
    p.velocity = nextPlayerVelocity

func stop_action() -> void:
    if !active: return
    if previousPlayerAction != Player.PlayerAction.ROPE && p.currentAction != previousPlayerAction:
        p.action_switched.emit(previousPlayerAction)
    reinit()
    p.behavior_stopped.emit(behaviorName)

func can_place_rope() -> bool:
    return p.currentAction == Player.PlayerAction.ROPE && !active && ammo > 0.0 && pb.target.active && pb.target.ref.is_in_group(&"anchorable")

func place_new_rope(_anchoredToRef: PhysicsBody3D, _offset: Vector3) -> Rope:
    for previousRope in Utils.get_children_of_type(_anchoredToRef, Rope):
        if previousRope is Rope:
            previousRope.anchor.interact_start(player)
            previousRope.anchor.interact_stop()
    var newRope: Rope = RopeRes.instantiate()
    newRope.transform.origin = _offset
    newRope.anchoredTo = _anchoredToRef
    _anchoredToRef.add_child(newRope)
    return newRope

func place_and_grab_rope(_anchorRef: Node3D) -> void:
    p.adjacentRef = place_new_rope(_anchorRef, _anchorRef.to_local(pb.target.targetedPoint))
    start_action()

func toggle_extension_mode() -> void:
    if pb.jump.onFloorLastFrame: return
    ropeExtensionLocked = !ropeExtensionLocked

## Harness is halfway up player collision shape
func get_harness_position() -> Vector3:
    if !pb.crawl.active:
        return p.global_position + Vector3(0.0, p.playerShape.height / 2.0, 0.0)
    else:
        return p.global_position + Vector3(0.0, p.playerShape.radius, 0.0)

## get rope climb velocity from player input
func get_velocity_from_input(_delta: float) -> Vector3:
    # basic move velocity. code copied from move behavior
    var moveVelocity: Vector3 = Vector3(p.basis.x * p.moveDir.x + p.basis.z * p.moveDir.y).limit_length() * nextMoveSpeed
    
    # if length locked or above pivot, move normally
    if (ropeExtensionLocked && !pb.jump.onFloorLastFrame) || !ropeRef.lastPointBelowPivot:
        return moveVelocity
    else:
        # get direction of harness from this central line on XZ plane
        var centerToHarness: Vector3 = (ropeRef.pivotArm - ropeRef.pivotArm.dot(Const.GRAVITY_VECTOR) * Const.GRAVITY_VECTOR)
        var centerToHarnessLength: float = centerToHarness.length()
        var centerToHarnessDir: Vector3 = centerToHarness / centerToHarnessLength
        
        # Calculate normal of plane player is climbing against. center to harness by default
        var climbNormal: Vector3 = Vector3.ZERO
        var spaceState := p.get_world_3d().direct_space_state
        var wallClimbQuery := PhysicsRayQueryParameters3D.create(
            ropeRef.lastPoint,
            ropeRef.lastPoint - centerToHarness * 1.25,
            0b00000000000000001111
        )
        var wallClimbQueryResult := spaceState.intersect_ray(wallClimbQuery)
        var moveVelocityNormalized: Vector3 = moveVelocity.normalized()
        if !wallClimbQueryResult.is_empty():
            climbNormal = (wallClimbQueryResult.normal - wallClimbQueryResult.normal.dot(Const.GRAVITY_VECTOR) * Const.GRAVITY_VECTOR).normalized()
        else:
            # player is hanging in the air. to avoid weird behavior when directly under pivot, use point behind player instead for climb normal
            var pivotCenterAtLastHeight: Vector3 = Vector3(ropeRef.pivotPoint.x, ropeRef.lastPoint.y, ropeRef.pivotPoint.z)
            var pivotToBehindPlayer = (pivotCenterAtLastHeight + p.basis.z) - ropeRef.pivotPoint
            climbNormal = (pivotToBehindPlayer - pivotToBehindPlayer.dot(Const.GRAVITY_VECTOR) * Const.GRAVITY_VECTOR).normalized()
        
        # player movement along climb normal axis
        var climbNormalDotMove: float = climbNormal.dot(moveVelocityNormalized)
        # base velocity towards pivot scaled by move input
        var ropeDirVelocity := (ropeRef.pivotArmDir * p.moveDirLength).limit_length() * nextMoveSpeed
        # scale velocity components using movement in collision direction
        var ropeDirComponent = ropeDirVelocity * climbNormalDotMove
        var moveComponent: Vector3 = moveVelocity * sin(acos(climbNormalDotMove))
        # bool for certain behaviors that only happen in one direction
        var isMovingUp: bool = ropeDirComponent.dot(ropeRef.pivotArmDir) < 0
        # 15 deg is ~0.25 radians. scale allowable angle with pivot arm length, with target at 10m and shortest clamped to 5m
        var climbAngleValid = angleFromGravityVector < 2.5 / max(5.0, ropeRef.pivotArmLength)
        # player can only climb surface normals that are within 90 degrees of centerToHarness
        var validClimbNormal: bool = climbNormal.dot(centerToHarnessDir) > 0.01
        # distance along y axis from pivot to player
        var yDiff = ropeRef.pivotPoint.y - p.global_position.y
        
        # activate vault if near to pivot and stop climbing up. vault behavior handles the last portion of climbup
        if pb.vault.can_act() && isMovingUp && yDiff > p.standingHeight * 0.85 && yDiff < pb.vault.LEDGE_CAST_LENGTH:
            pb.vault.unhandledInput = true
        
        # if not on floor
        if !pb.jump.onFloorLastFrame:
            # Only give player air control if they're moving down or the rope angle makes sense
            if yDiff > p.standingHeight && climbAngleValid && validClimbNormal || !isMovingUp:
                return moveComponent + ropeDirComponent
        # player is on floor
        else:
            # check if player will collide with geometry moving in their current direction
            var floorMoveWallQuery := PhysicsRayQueryParameters3D.create(
                ropeRef.lastPoint + moveVelocityNormalized * p.standingRadius,
                ropeRef.lastPoint + moveVelocityNormalized * (p.standingRadius + nextMoveSpeed * p.moveDirLength * _delta),
                0b00000000000000001111
            )
            var floorMoveWallQueryResult := spaceState.intersect_ray(floorMoveWallQuery)
            # no walls if empty collision
            if floorMoveWallQueryResult.is_empty():
                # only climb rope when close enough
                if centerToHarnessLength > 0.1 || !isMovingUp:
                    return moveVelocity
                return moveComponent + ropeDirComponent
            # use collision normal as new climbNormal and recalculate anything that depends on it
            climbNormal = (floorMoveWallQueryResult.normal - floorMoveWallQueryResult.normal.dot(Const.GRAVITY_VECTOR) * Const.GRAVITY_VECTOR).normalized()
            validClimbNormal = climbNormal.dot(centerToHarnessDir) > 0.01
            climbNormalDotMove = climbNormal.dot(moveVelocityNormalized)
            moveComponent =  moveVelocity * sin(acos(climbNormalDotMove))
            # if player can climb
            if validClimbNormal:
                # default climb behavior for a valid climb angle
                if climbAngleValid:
                    return moveComponent + ropeDirComponent
                # otherwise, combine move component with movement towards pivot center
                else:
                    return moveComponent + (centerToHarnessDir * p.moveDirLength).limit_length() * nextMoveSpeed * climbNormalDotMove
    return Vector3.ZERO

## Tangent acceleration that acts as a centering force while the player is below the pivot
func get_tangent_acceleration(_delta: float) -> Vector3:
    var tangentAcceleration: Vector3 = Vector3.ZERO
    if ropeRef.lastPointBelowPivot && !pb.jump.onFloorLastFrame:
        var tangentDir = ropeRef.pivotArmDir.rotated(Const.GRAVITY_VECTOR.cross(ropeRef.pivotArmDir).normalized(), deg_to_rad(-90))
        tangentAcceleration = tangentDir * Const.GRAVITY * sin(angleFromGravityVector) * _delta * p.ROPE_TANGENT_GRAVITY_MULTIPLIER * ropeRef.pivotArmLength
    return tangentAcceleration
