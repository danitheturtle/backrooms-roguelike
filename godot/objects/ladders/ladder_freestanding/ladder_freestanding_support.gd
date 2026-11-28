class_name LadderFreestandingSupport
extends Holdable
# implements Targetable

## Override all holdable functions to make this object defer to the parent ladder

@export var ladder: LadderFreestanding

func get_grabbed() -> bool: return ladder.mass <= player.MAX_GRAB_MASS
func get_dragged() -> bool: return ladder.mass > player.MAX_GRAB_MASS

func _ready() -> void:
    body_entered.connect(on_body_entered)

func _physics_process(_delta: float) -> void:
    # cap linear velocity for all holdable objects
    if linear_velocity.length_squared() > 1024.0:
        linear_velocity = linear_velocity.normalized() * 32.0
    if angular_velocity.length_squared() > 1024.0:
        angular_velocity = angular_velocity.normalized() * 32.0

func activate():
    ladder.activate()

func deactivate(_actionTimerStoppedAt: float) -> bool:
    return ladder.deactivate(_actionTimerStoppedAt)

func interact_start(_player: Player) -> PhysicsBody3D:
    player = _player
    ladder.interact_start(_player)
    return ladder

func add_collision_exception(_body: Node3D) -> void:
    ladder.add_collision_exception(_body)

func del_collision_exception(_body: Node3D) -> void:
    ladder.del_collision_exception(_body)

func interact_stop():
    player = null
    ladder.interact_stop()

func on_throw(): pass

func on_rotate_start(): pass

func on_rotate_stop(): pass

func apply_hover_self_only(_hoverColor: Color = Const.COLOR_OUTLINE_TARGETABLE):
    super.apply_hover_material(_hoverColor)

func apply_hover_material(_hoverColor: Color = Const.COLOR_OUTLINE_TARGETABLE):
    apply_hover_self_only(_hoverColor)
    ladder.apply_hover_self_only(_hoverColor)

func clear_hover_self_only():
    super.clear_hover_material()

func clear_hover_material():
    clear_hover_self_only()
    ladder.clear_hover_self_only()

func on_body_entered(body: PhysicsBody3D):
    ladder.on_body_entered(body)
