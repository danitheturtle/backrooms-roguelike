class_name ObjectPlacementPuzzle
extends Area3D

const SNAP_TWEENER_LENGTH: float = 0.15

signal solved

@export var solverProp: Holdable = null
@export var targetAlignment: Marker3D = null

var solverInside: bool = false
var puzzleSolved: bool = false

func _ready() -> void:
    solverInside = false
    puzzleSolved = false
    body_entered.connect(on_body_entered)
    body_exited.connect(on_body_exited)

func _process(_delta: float) -> void:
    if solverInside:
        # ensure solver is facing the right way
        var dotProductDifferenceZ = targetAlignment.global_basis.z.dot(solverProp.global_basis.z)
        var dotProductDifferenceY = targetAlignment.global_basis.y.dot(solverProp.global_basis.y)
        if dotProductDifferenceZ <= 0.85 || dotProductDifferenceY <= 0.85:
            process_partial_solution(_delta)
        elif !puzzleSolved && !State.player.behaviors.rotate.active:
            puzzleSolved = true
            if State.player.behaviors.grab.active && State.player.behaviors.grab.grabbedRef == solverProp:
                State.player.behaviors.grab.grabbedRef.remove_from_group(&"targetable")
                State.player.behaviors.grab.stop_action()
            elif State.player.behaviors.drag.active && State.player.behaviors.drag.grabbedRef == solverProp:
                State.player.behaviors.drag.draggedRef.remove_from_group(&"targetable")
                State.player.behaviors.drag.stop_action()
            solverProp.disable_mode = CollisionObject3D.DISABLE_MODE_MAKE_STATIC
            solverProp.process_mode = Node.PROCESS_MODE_DISABLED
            var snapTweener = create_tween().bind_node(self)
            snapTweener.set_trans(Tween.TRANS_SINE)
            snapTweener.tween_property(solverProp, "global_transform", targetAlignment.global_transform, SNAP_TWEENER_LENGTH)
            snapTweener.tween_callback(on_solved)

func process_partial_solution(_delta: float) -> void: pass

func on_solved() -> void:
    solved.emit()
    queue_free()

func on_body_entered(_other: Node3D) -> void:
    if _other == solverProp:
        solverInside = true

func on_body_exited(_other: Node3D) -> void:
    if _other == solverProp:
        solverInside = false
