class_name MoveBehavior
extends PlayerBehavior

# this behavior does not have an active state

const cannotTransitionFrom: Array[StringName] = [&"rope", &"climb", &"vault"]

func _init(_player: Player) -> void:
    super._init(_player)
    behaviorName = &"move"

func can_act() -> bool:
    return pb.none(cannotTransitionFrom)

func process_action(_delta: float) -> void:
    # basic movement, skip for behaviors that have their own locomotion6
    if can_act():
        var movementSpeed: float = get_current_move_speed() + pb.crouch.slideVelocity
        # dampen side-to-side movement when crawling
        var moveDirXComponent  = p.moveDir.x 
        if pb.crawl.active:
            moveDirXComponent *= p.CRAWL_STRAFE_DAMPING
        elif pb.film_camera.active:
            moveDirXComponent *= p.CAMERA_STRAFE_DAMPING
        #multiply basis vectors by input direction. preserve vertical velocity
        p.velocity = Vector3(0,p.velocity.y,0) + Vector3(p.basis.x * moveDirXComponent + p.basis.z * p.moveDir.y).limit_length() * movementSpeed

func get_current_move_speed() -> float:
    if pb.crawl.active:
        return p.EXTRA_SLOW_SPEED
    if pb.rope.active:
        if pb.crouch.active && p.SLOWED_SPEED < p.CLIMB_SPEED:
            return p.SLOWED_SPEED
        else:
            return p.CLIMB_SPEED
    elif pb.sprint.active:
        # sprint behavior / hotkey is reused for these behaviors as a slowed down 'precision' movement mode
        if pb.some([&"grab", &"film_camera"]):
            return p.PRECISION_MOVE_SPEED
        else:
            return p.SPRINT_SPEED
    elif pb.film_camera.active:
        return 0.0
    elif pb.some([&"crouch", &"squeeze", &"drag"]):
        return p.SLOWED_SPEED
    elif pb.grab.active:
        return p.GRAB_SPEED
    else:
        return p.PLAYER_SPEED
