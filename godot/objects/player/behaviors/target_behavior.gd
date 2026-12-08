class_name TargetBehavior
extends PlayerBehavior

const HoverMaterialRef = preload("res://assets/materials/HoverOverObject/HoverOverObject.tres")
const cannotTransitionFrom: Array[StringName] = [&"sprint", &"drag", &"grab", &"film_camera"]

static func get_hover_materials(mesh: MeshInstance3D) -> Array[Material]:
    var hoverMaterials: Array[Material] = []
    for nextMaterial in Utils.get_materials_on_mesh(mesh):
        var dupedHoverMaterial = HoverMaterialRef.duplicate()
        dupedHoverMaterial.next_pass = nextMaterial
        dupedHoverMaterial.set_shader_parameter("outline_color", Const.COLOR_OUTLINE_TARGETABLE)
        hoverMaterials.append(dupedHoverMaterial)
    return hoverMaterials

# garunteed to be in targetable group, a pseudo-interface with shared methods. see obsidian docs
var ref: CollisionObject3D
var justInteracted: bool
var targetRayCast: RayCast3D
var targetedPoint: Vector3

## target behavior uses ref to determine whether its active
func get_active() -> bool: return ref != null

func set_active(_nextVal: bool) -> void: pass

func _init(_player: Player) -> void:
    super._init(_player)
    behaviorName = &"target"

func player_ready() -> void:
    targetRayCast = p.get_node("Camera/TargetRayCast")
    targetRayCast.target_position.z = -p.TARGETING_DISTANCE
    targetedPoint = Vector3.ZERO

func reinit() -> void:
    justInteracted = false
    if ref != null:
        ref.clear_hover_material()
        p.behavior_stopped.emit(behaviorName)
    ref = null

func can_act() -> bool:
    return pb.none(cannotTransitionFrom)

func start_action() -> void:
    p.behavior_started.emit(behaviorName)

func process_action(_delta: float) -> void:
    targetedPoint = targetRayCast.get_collision_point()
    if !can_act(): return
    var nextTargetRef = targetRayCast.get_collider()
    if ref != nextTargetRef:
        stop_action()
        if nextTargetRef != null && nextTargetRef.is_in_group(&"targetable") && nextTargetRef != pb.climb.climbedRef:
            ref = nextTargetRef
            start_action()
            match p.currentAction:
                Player.PlayerAction.ROPE:
                    if pb.rope.can_place_rope():
                        ref.apply_hover_material(Const.COLOR_OUTLINE_ANCHORABLE)
                    elif pb.rope.active && ref is Holdable && ref.mass <= p.MAX_GRAB_MASS:
                        ref.apply_hover_material()
                    elif ref.is_in_group(&"targetable") && !(ref is Holdable):
                        ref.apply_hover_material()
                Player.PlayerAction.FLASHLIGHT,Player.PlayerAction.HOLD:
                    ref.apply_hover_material()

func stop_action() -> void:
    reinit()

# some targetable things like buttons might be actavatable in states where holding isn't possible
func stop_if_target_is_holdable():
    if ref is Holdable: stop_action()

func on_action_switched(_nextAction: Player.PlayerAction) -> void:
    if _nextAction == Player.PlayerAction.HOLD && ref != null && ref.is_in_group(&"targetable"):
        ref.apply_hover_material(Const.COLOR_OUTLINE_TARGETABLE)
    elif _nextAction == Player.PlayerAction.ROPE && !pb.rope.active && ref != null:
        if ref.is_in_group(&"anchorable") && pb.rope.can_place_rope():
            ref.apply_hover_material(Const.COLOR_OUTLINE_ANCHORABLE)
        elif ref.is_in_group(&"targetable"):
            ref.clear_hover_material()
