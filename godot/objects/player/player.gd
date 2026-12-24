extends CharacterBody3D
class_name Player

@warning_ignore("unused_signal") signal behavior_started
@warning_ignore("unused_signal") signal behavior_stopped
@warning_ignore("unused_signal") signal action_switched

enum PlayerAction { HOLD, FLASHLIGHT, ROPE, FILM_CAMERA }

var behaviors: BehaviorState = BehaviorState.new(self)
var b: BehaviorState:
    get: return behaviors

@export var PLAYER_SPEED: float = 3.0
@export var PLAYER_MASS: float = 40.0
@export var SPRINT_SPEED: float = 6.0
@export var SLOWED_SPEED: float = 1.5
@export var EXTRA_SLOW_SPEED: float = 0.6
@export var CLIMB_SPEED: float = 1.75
@export var GRAB_SPEED: float = 2.5
@export var PRECISION_MOVE_SPEED: float = 1.75
@export var SHOVING_FORCE: float = 2.0
@export var STRONGER_DOWNWARD_GRAVITY_THRESHOLD: float = 5.0
@export var STRONGER_GRAVITY_MULTIPLIER: float = 2.0
@export var ROPE_TANGENT_GRAVITY_MULTIPLIER: float = 10.0
@export var JUMP_IMPULSE: float = 6.5
@export var CROUCH_HEIGHT: float = 0.95
@export var CRAWL_HEIGHT: float = 0.45
@export var SQUEEZE_RADIUS: float = 0.2
@export var SLOWED_CAMERA_DAMPING: float = 0.6
@export var PHOTOGRAPHY_CAMERA_DAMPING: float = 0.35
@export var SLIDE_IMPULSE: float = 7.5
@export var SLIDE_DECELERATION: float = 20.0
@export var CRAWL_STRAFE_DAMPING: float = 0.25
@export var CAMERA_STRAFE_DAMPING: float = 0.8
@export var MAX_STEP_HEIGHT: float = 0.3
@export var VAULT_DURATION: float = 0.4
@export var TARGETING_DISTANCE: float = 2.0
@export var MAX_GRAB_MASS: float = 15.0
@export var MAX_DRAG_MASS: float = 150.0
@export var KILL_FLOOR_Y: float = -512.0
@export var MAX_UNMOVING_AIRTIME: float = 7.5
@export var ROTATED_INERTIA: Vector3 = Vector3(0.25,0.25,0.25)
@export var GRABBED_DAMP_FACTOR: float = 50.0
@export var STARTING_ROPE_AMMO: int = 5
@export var VAULT_RAYCAST_DIST: float = -0.45
@export var VAULT_RAYCAST_AIR_DIST: float = -1.0

# child nodes
@onready var camera: Camera3D = $Camera
@onready var playerCollider: CollisionShape3D = $PlayerCollisionShape3D
@onready var playerShape: Shape3D = playerCollider.shape
@onready var roomForStateChangeArea: Area3D = $RoomForStateChangeDetector
@onready var roomForStateChangeCollider: CollisionShape3D = $RoomForStateChangeDetector/StateChangeCollisionShape3D
@onready var roomForStateChangeShape: CapsuleShape3D = roomForStateChangeCollider.shape
@onready var adjacentDetectorArea: Area3D = $AdjacentDetector
@onready var actionTimer: Timer = $ActionTimer
@onready var interactTimer: Timer = $InteractTimer
@onready var sprintTimer: Timer = $SprintTimer

# local state
var moveDir: Vector2
var moveDirLength: float
var lookDir: Vector2
var lookDirLength: float
var movePriority: Dictionary[StringName, bool]
var airtimeAtZeroVelocity: float
var lastPosition: Vector3
# timers
var actionTimerStoppedAt: float
var interactTimerStoppedAt: float
var sprintTimerStoppedAt: float
# tracked via roomForStateChangeArea
var nearbyBodies: Dictionary[Node3D, bool] = {}
# some objects change player controls contextually based on adjacency, eg ladders
var adjacentRef: Node3D
# player can switch actions via the action wheel. track here
var currentAction: PlayerAction

# defaults stored at runtime
var standingHeight: float
var standingRadius: float
var cameraTopOffset: float
var grabArmShapeRadius: float

# TODO: remove this
var skippedTutorialStart: bool = false

func reinit() -> void:
    moveDir = Vector2.ZERO
    lookDir = Vector2.ZERO
    movePriority = { left = false, right = false, forward = false, backward = false }
    airtimeAtZeroVelocity = -1.0
    actionTimerStoppedAt = -1.0
    interactTimerStoppedAt = -1.0
    sprintTimerStoppedAt = -1.0
    adjacentRef = null
    currentAction = PlayerAction.HOLD
    global_position = Vector3.ZERO
    global_rotation = Vector3.ZERO
    actionTimer.stop()
    interactTimer.stop()
    sprintTimer.stop()
    set_default_positions()
    for nextBehavior: PlayerBehavior in b.all(): nextBehavior.reinit()
    # disable until level_ready
    process_mode = Node.PROCESS_MODE_DISABLED

func _ready() -> void:
    State.player = self
    standingHeight = playerShape.height
    standingRadius = playerShape.radius
    cameraTopOffset = playerShape.height - camera.position.y
    # wire up signals
    roomForStateChangeArea.body_entered.connect(on_room_for_state_change_body_entered)
    roomForStateChangeArea.body_exited.connect(on_room_for_state_change_body_exited)
    adjacentDetectorArea.body_entered.connect(on_adjacent_entered)
    adjacentDetectorArea.body_exited.connect(on_adjacent_exited)
    adjacentDetectorArea.area_entered.connect(on_adjacent_area_entered)
    adjacentDetectorArea.area_exited.connect(on_adjacent_area_exited)
    set_long_press_delay(GameSettings.LongPressDelay)
    actionTimer.timeout.connect(on_action_timer_ended)
    interactTimer.timeout.connect(on_interact_timer_ended)
    sprintTimer.timeout.connect(on_sprint_timer_ended)
    action_switched.connect(on_action_switched)
    SignalBus.release_mouse.connect(on_release_mouse)
    for nextBehavior: PlayerBehavior in b.all(): nextBehavior.player_ready()
    reinit()

func _physics_process(_delta: float) -> void:
    # all behaviors are called before move_and_slide. Behaviors that need processing after move_and_slide self-defer
    for nextBehavior: PlayerBehavior in b.all():
        nextBehavior.process_action(_delta)
    move_and_slide()
    # post-movement sanity checks
    airtime_check(_delta)
    prevent_out_of_bounds(_delta)
    # store position at the end of the frame
    lastPosition = global_transform.origin

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion:
        handle_mouse_input(event)
    elif event is InputEventJoypadMotion:
        handle_axis_input(event)
    else:
        handle_key_input(event)

func set_default_positions() -> void:
    playerShape.height = standingHeight
    playerShape.radius = standingRadius
    playerCollider.position.y = standingHeight / 2.0
    playerCollider.rotation.z = 0.0
    roomForStateChangeShape.height = standingHeight
    roomForStateChangeShape.radius = standingRadius
    roomForStateChangeCollider.position.y = standingHeight / 2.0
    camera.position.y = standingHeight - cameraTopOffset
    b.flashlight.light.position.x = b.flashlight.offset.x
    b.flashlight.light.position.y = b.flashlight.offset.y

func set_long_press_delay(_newDelay: float) -> void:
    actionTimer.wait_time = _newDelay
    interactTimer.wait_time = _newDelay
    sprintTimer.wait_time = _newDelay

func can_shape_change():
    var detectedCollisions: Array[Node3D] = nearbyBodies.keys()
    if detectedCollisions.size() == 0: return true
    var canShapeChangeResult := false
    for nextNearbyBody: Node3D in nearbyBodies.keys():
        if nextNearbyBody is Holdable && nextNearbyBody.mass <= MAX_GRAB_MASS:
            canShapeChangeResult = true
    return canShapeChangeResult

func airtime_check(_delta: float):
    # if player is in the air for more than n seconds with very small velocity, stop colliding with game objects
    if b.unstuck.can_act():
        airtimeAtZeroVelocity += _delta
        if airtimeAtZeroVelocity > MAX_UNMOVING_AIRTIME:
            b.unstuck.start_action()
    elif !Utils.equalsf(airtimeAtZeroVelocity, 0.0):
        airtimeAtZeroVelocity = 0.0

func prevent_out_of_bounds(_delta: float):
    if global_position.y < KILL_FLOOR_Y:
        velocity = Vector3.ZERO
        b.stop()
        b.stand.start_action()
        var possibleSpawns: Array = Utils.get_children_of_type(LevelManager.root, PlayerSpawn, true)
        # pick one randomly
        var randomSpawnIndex: int = randi_range(0,possibleSpawns.size()-1)
        if possibleSpawns[randomSpawnIndex] != null && possibleSpawns[randomSpawnIndex] is PlayerSpawn:
            global_transform = possibleSpawns[randomSpawnIndex].global_transform

func get_colliding_bodies() -> Dictionary[CollisionObject3D, bool]:
    var uniqueBodies: Dictionary[CollisionObject3D, bool] = {}
    var colCount: int = get_slide_collision_count()
    for i in colCount:
        var nextCol: KinematicCollision3D = get_slide_collision(i)
        # one kinematic collision can represent colliding with multiple bodies, especially while stuck
        var subColCount: int = nextCol.get_collision_count()
        for j in subColCount:
            var nextSubCol: Object = nextCol.get_collider(j)
            if nextSubCol is CollisionObject3D && nextSubCol.get_collision_layer_value(1):
                uniqueBodies[nextSubCol as CollisionObject3D] = true
    return uniqueBodies

func on_room_for_state_change_body_entered(_body: Node3D) -> void:
    nearbyBodies[_body] = true

func on_room_for_state_change_body_exited(_body: Node3D) -> void:
    nearbyBodies.erase(_body)
    if (b.squeeze.active && !Input.is_action_pressed("squeeze")):
        if (b.stand.can_act()):
            b.stand.start_action()
            if (Input.is_action_pressed("sprint")):
                b.sprint.start_action()

func on_adjacent_entered(body: Node3D) -> void:
    # some objects don't need an activation area, detect them directly
    if (body.is_in_group("climbable") && body.get_node_or_null("ActivationArea") == null):
        adjacentRef = body

func on_adjacent_exited(body: Node3D) -> void:
    if (adjacentRef == body && body.get_node_or_null("ActivationArea") == null):
        adjacentRef = null

func on_adjacent_area_entered(_area: Node3D) -> void:
    if _area is Rope || _area.is_in_group("climbable"):
        adjacentRef = _area
        return
    var areaParent = _area.get_parent()
    if (areaParent is Rope || areaParent.is_in_group("climbable")):
        adjacentRef = areaParent

func on_adjacent_area_exited(_area: Node3D) -> void:
    if _area == adjacentRef || _area.get_parent() == adjacentRef:
        adjacentRef = null

func on_action_timer_ended():
    actionTimerStoppedAt = actionTimer.wait_time

func on_interact_timer_ended():
    interactTimerStoppedAt = interactTimer.wait_time

func on_sprint_timer_ended():
    sprintTimerStoppedAt = sprintTimer.wait_time

func on_release_mouse():
    lookDir = Vector2.ZERO

func on_action_switched(_nextAction: PlayerAction) -> void:
    currentAction = _nextAction
    for nextBehavior: PlayerBehavior in b.all():
        nextBehavior.on_action_switched(_nextAction)

func handle_mouse_input(event: InputEventMouseMotion) -> void:
    if InputManager.mouseCaptured:
        lookDir = event.screen_relative / 100.0
        lookDirLength = lookDir.length()
        get_tree().root.set_input_as_handled()

## This is where the gamefeel secret sauce is cooked
## one action trickles to one function call, where various side effects can happen
func handle_key_input(event: InputEvent ) -> void:
    var eventHandled: bool = false
    var moveJustReleased: bool = false
    if (event.is_action_pressed(&"jump")):
        # try standing from crawling
        if (b.crawl.active && b.crouch.can_act()):
            b.crouch.tryStandAfterCrouching = true
            b.crouch.start_action()
        # stand from crouching
        elif (b.crouch.active && b.stand.can_act()):
            b.stand.start_action()
        # climb if possible
        elif (b.climb.can_act() && !Input.is_action_pressed(&"sprint")):
            b.climb.start_action()
        # attach to rope if possible
        elif (b.rope.can_act() && !Input.is_action_pressed(&"sprint")):
            b.rope.start_action()
        # vault/jump if possible. one of these actions will happen next; synced to physics
        elif b.jump.active:
            b.jump.secondInput = true
            if b.vault.can_act():
                b.vault.unhandledInput = true
        else:
            # seperate unhandledInputs because can_act() conditions diverge
            if b.vault.can_act():
                b.vault.unhandledInput = true
            if b.jump.can_act():
                b.jump.unhandledInput = true
            # if player can't jump, they might still be able to drop off of climbed object
            else:
                if b.rope.active:
                    b.rope.stop_action()
                if b.climb.active:
                    b.climb.stop_action()
        eventHandled = true
    elif (event.is_action_released(&"jump")):
        if !b.jump.secondInput && b.vault.unhandledInput && moveDirLength == 0.0:
            b.vault.unhandledInput = false
        eventHandled = true
    elif (event.is_action_pressed(&"crouch")):
        # always crouch immediately on key press; track previous behavior
        if b.crouch.can_act():
            b.crouch.tryStandAfterCrouching = false
            if b.crawl.active:
                b.crouch.previousBehavior = &"crawl"
            else:
                b.crouch.previousBehavior = &"stand"
            b.crouch.start_action()
        eventHandled = true
    elif (event.is_action_released(&"crouch")):
        # do nothing if action was captured on pressed
        if !b.crouch.previousBehavior.is_empty():
            b.crouch.previousBehavior = &""
        # stand from crouch
        elif b.crouch.active && b.stand.can_act():
            b.stand.start_action()
        eventHandled = true
    elif (event.is_action_pressed(&"crawl")):
        if b.crawl.can_act():
            b.crawl.start_action()
        elif b.crawl.active && b.crouch.can_act():
            b.crawl.stop_action()
            b.crouch.tryStandAfterCrouching = true
            b.crouch.start_action()
        eventHandled = true
    elif (event.is_action_pressed(&"increment_squeeze")):
        if b.photo.active:
            b.photo.activeCamera.increment_fstop(1)
        elif (b.squeeze.can_act()):
            b.squeeze.start_action()
        eventHandled = true
    elif (event.is_action_released(&"increment_squeeze")):
        if !b.photo.active:
            # shimmy works on a toggle
            if (b.squeeze.justSqueezed && b.shimmy.active):
                b.squeeze.justSqueezed = false
            elif (b.squeeze.active && (b.stand.can_act() || b.shimmy.active)):
                b.stand.start_action()
        eventHandled = true
    elif (event.is_action_pressed(&"action")):
        actionTimerStoppedAt = -1.0
        actionTimer.start()
        match currentAction:
            PlayerAction.HOLD:
                if b.grab.active:
                    b.grab.grabbedRef.activate()
                elif b.drag.active:
                    b.drag.draggedRef.activate()
            PlayerAction.ROPE:
                if b.rope.active:
                    b.rope.toggle_extension_mode()
                elif b.rope.can_place_rope():
                    b.rope.place_and_grab_rope(b.target.ref)
            PlayerAction.FLASHLIGHT:
                pass
            PlayerAction.FILM_CAMERA:
                pass
        eventHandled = true
    elif (event.is_action_released(&"action")):
        actionTimerStoppedAt = actionTimer.wait_time - actionTimer.time_left
        actionTimer.stop()
        match currentAction:
            PlayerAction.HOLD:
                if b.grab.active:
                    b.throw.unhandledInput = !b.grab.grabbedRef.deactivate(actionTimerStoppedAt)
                elif b.drag.active:
                    b.drag.draggedRef.deactivate(actionTimerStoppedAt)
            PlayerAction.ROPE:
                if b.rope.active:
                    b.rope.toggle_extension_mode()
                elif b.rope.can_place_rope():
                    b.rope.place_and_grab_rope(b.target.ref)
            PlayerAction.FLASHLIGHT:
                if (!Utils.equalsf(actionTimerStoppedAt, actionTimer.wait_time)):
                    if b.flashlight.can_act():
                        b.flashlight.start_action()
                    else:
                        b.flashlight.stop_action()
            PlayerAction.FILM_CAMERA:
                if (!Utils.equalsf(actionTimerStoppedAt, actionTimer.wait_time) && b.photo.active):
                    b.photo.activeCamera.take_photo()
        eventHandled = true
    elif (event.is_action_pressed(&"interact")):
        interactTimerStoppedAt = -1.0
        interactTimer.start()
        if currentAction == PlayerAction.FILM_CAMERA:
            if b.photo.can_act():
                b.photo.start_action()
        elif b.target.active:
            if b.grab.can_act():
                b.grab.start_action()
            elif b.drag.can_act():
                b.drag.start_action()
            elif b.rope.can_place_rope():
                b.rope.place_and_grab_rope(b.target.ref)
            elif not b.target.ref is Holdable:
                b.target.justInteracted = true
                b.target.ref.interact_start(self)
        elif b.grab.active:
            b.rotate.start_action()
        eventHandled = true
    elif (event.is_action_released(&"interact")):
        interactTimerStoppedAt = interactTimer.wait_time - interactTimer.time_left
        interactTimer.stop()
        if currentAction == PlayerAction.FILM_CAMERA:
            if b.photo.active:
                SignalBus.release_mouse.emit()
        else:
            b.rotate.stop_action()
            if b.drag.justDragged:
                b.drag.justDragged = false
            elif b.grab.justGrabbed:
                b.grab.justGrabbed = false
            elif b.target.justInteracted:
                b.target.justInteracted = false
                b.target.ref.interact_stop()
            elif b.drag.active && !Utils.equalsf(interactTimerStoppedAt, interactTimer.wait_time):
                b.drag.stop_action()
            elif (b.grab.active && !Utils.equalsf(interactTimerStoppedAt, interactTimer.wait_time) && b.rotate.rotationDelta < 100.0):
                b.grab.stop_action()
        eventHandled = true
    elif (event.is_action_pressed(&"reorient")):
        b.rotate.keepUpright = true
    elif (event.is_action_released(&"reorient")):
        b.rotate.keepUpright = false
    elif (event.is_action_pressed(&"zoom_in")):
        if b.photo.active:
            if b.sprint.active:
                b.photo.activeCamera.focus_further(300)
            else:
                b.photo.activeCamera.zoom_in(3)
        elif b.grab.active:
            b.grab.increase_held_distance()
        elif b.drag.active:
            b.drag.increase_held_distance()
        eventHandled = true
    elif (event.is_action_pressed(&"zoom_out")):
        if b.photo.active:
            if b.sprint.active:
                b.photo.activeCamera.focus_closer(300)
            else:
                b.photo.activeCamera.zoom_out(3)
        elif b.grab.active:
            b.grab.decrease_held_distance()
        elif b.drag.active:
            b.drag.decrease_held_distance()
        eventHandled = true
    elif (event.is_action_pressed(&"decrement")):
        if b.photo.active:
            b.photo.activeCamera.decrement_fstop(1)
    elif (event.is_action_pressed(&"sprint")):
        sprintTimerStoppedAt = -1.0
        sprintTimer.start()
        if (b.climb.active):
            b.climb.stop_action()
        if (b.rope.active):
            b.rope.stop_action()
        if b.crawl.active && b.crouch.can_act():
            b.crouch.start_action()
        if (b.sprint.can_act()):
            b.sprint.start_action()
        elif b.sprint.active:
            b.sprint.stop_action()
        eventHandled = true
    elif (event.is_action_released(&"sprint")):
        sprintTimerStoppedAt = sprintTimer.wait_time - sprintTimer.time_left
        sprintTimer.stop()
        if Utils.equalsf(sprintTimerStoppedAt, sprintTimer.wait_time):
            b.sprint.stop_action()
        eventHandled = true
    elif (event.is_action_pressed(&"forward")):
        moveDir = Vector2(moveDir.x, -1)
        eventHandled = true
    elif (event.is_action_released(&"forward")):
        moveDir = Vector2(moveDir.x, 1.0 if Input.is_action_pressed(&"backward") else 0.0)
        moveJustReleased = true
        eventHandled = true
    elif (event.is_action_pressed(&"backward")):
        moveDir = Vector2(moveDir.x, 1)
        eventHandled = true
    elif (event.is_action_released(&"backward")):
        moveDir = Vector2(moveDir.x, -1.0 if Input.is_action_pressed(&"forward") else 0.0)
        moveJustReleased = true
        eventHandled = true
    elif (event.is_action_pressed(&"left")):
        moveDir = Vector2(-1.0, moveDir.y)
        eventHandled = true
    elif (event.is_action_released(&"left")):
        moveDir = Vector2(1.0 if Input.is_action_pressed(&"right") else 0.0, moveDir.y)
        moveJustReleased = true
        eventHandled = true
    elif (event.is_action_pressed(&"right")):
        moveDir = Vector2(1.0, moveDir.y)
        eventHandled = true
    elif (event.is_action_released(&"right")):
        moveDir = Vector2(-1.0 if Input.is_action_pressed(&"left") else 0.0, moveDir.y)
        moveJustReleased = true
        eventHandled = true
    # handle pause game
    elif (event.is_action_pressed(&"pause_game")):
        if b.photo.active:
            b.photo.stop_action()
        elif b.debug.active:
            b.debug.stop_action()
        else:
            SignalBus.game_paused.emit()
            SignalBus.goto_pause_menu.emit()
        eventHandled = true
    elif (event.is_action_pressed(&"skip_start")):
        if !skippedTutorialStart:
            skippedTutorialStart = true
            global_position = Vector3(17.25, 3.5, 68.0)
        eventHandled = true
    elif (event.is_action_pressed(&"debug_menu")):
        if b.debug.can_act():
            b.debug.start_action()
        elif b.debug.active:
            b.debug.stop_action()
    moveDir = moveDir.normalized()
    moveDirLength = moveDir.length()
    # if the player just stopped moving and jump isn't held, stop trying to vault and fall to the floor instead
    if moveJustReleased && moveDirLength < 0.1 && !b.jump.secondInput && !Input.is_action_pressed(&"jump") && behaviors.vault.unhandledInput:
        behaviors.vault.unhandledInput = false
    # tell game event was handled and stop propagating
    if (eventHandled):
        get_tree().root.set_input_as_handled()

func handle_axis_input(event: InputEventJoypadMotion) -> void:
    var eventHandled: bool = false
    var moveJustReleased: bool = false
    #Vertical joystick movement
    if (event.is_action(&"forward") || event.is_action(&"backward")):
        moveDir = Vector2(moveDir.x, event.axis_value)
        if moveDir.x < 0.1:
            moveJustReleased = true
        eventHandled = true
    #Horizontal joystick movement
    if (event.is_action(&"left") || event.is_action(&"right")):
        moveDir = Vector2(event.axis_value, moveDir.y)
        if moveDir.y < 0.1:
            moveJustReleased = true
        eventHandled = true
    #camera
    if (event.is_action(&"camera_down") || event.is_action(&"camera_up")):
        lookDir = Vector2(lookDir.x, event.axis_value)
        eventHandled = true
    if (event.is_action(&"camera_left") || event.is_action(&"camera_right")):
        lookDir = Vector2(event.axis_value, lookDir.y)
        eventHandled = true
    moveDirLength = moveDir.length()
    lookDirLength = lookDir.length()
    #If vectors are tiny, set to zero
    if (moveDirLength < 0.1):
        moveDir = Vector2.ZERO
        moveDirLength = 0.0
    if (lookDirLength < 0.1):
        lookDir = Vector2.ZERO
        lookDirLength = 0.0
    # if the player just stopped moving and jump isn't held, stop trying to vault and fall to the floor instead
    if moveJustReleased && moveDirLength < 0.1 && !Input.is_action_pressed(&"jump") && behaviors.vault.unhandledInput:
        behaviors.vault.unhandledInput = false
    # tell game event was handled and stop propagating
    if (eventHandled):
        get_tree().root.set_input_as_handled()
