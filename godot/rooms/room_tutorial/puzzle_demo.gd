extends Area3D

const INCORRECT_ROTATION_TIMEOUT = 3.5

@export var trackingObject: Node3D = null
@export var deleteOnSolved: Node3D = null
@export var alignment: Marker3D = null
@export var tutorialPopup: PopupForArea = null

var solverInside: bool = false
var incorrectRotationTimer: float = INCORRECT_ROTATION_TIMEOUT
var hintedPlayer: bool = false
var solutionTweener: Tween = null
var wallTweener: Tween = null

func _ready() -> void:
    solverInside = false
    body_entered.connect(on_body_entered)
    body_exited.connect(on_body_exited)

func _process(_delta: float) -> void:
    if solverInside:
        if State.player.behaviors.rotate.active:
            incorrectRotationTimer = INCORRECT_ROTATION_TIMEOUT
            return
        # ensure solver is facing the right way
        var dotProductDifferenceZ = alignment.global_basis.z.dot(trackingObject.global_basis.z)
        var dotProductDifferenceY = alignment.global_basis.y.dot(trackingObject.global_basis.y)
        if dotProductDifferenceZ <= 0.9 || dotProductDifferenceY <= 0.9:
            incorrectRotationTimer -= _delta
            if incorrectRotationTimer <= 0.0 && !hintedPlayer:
                hintedPlayer = true
                # TODO localization
                tutorialPopup.update_popup_text("Almost! Orientation is just as important as position.")
        # if solved and not tweening the fade out yet, apply solution and start tweens
        elif solutionTweener == null && wallTweener == null:
            if State.player.behaviors.grab.active:
                State.player.behaviors.grab.grabbedRef.remove_from_group(&"targetable")
                State.player.behaviors.grab.stop_action()
            trackingObject.process_mode = Node.PROCESS_MODE_DISABLED
            solutionTweener = create_tween()
            solutionTweener.set_trans(Tween.TRANS_SINE)
            solutionTweener.tween_property(trackingObject, "global_transform", alignment.global_transform, 0.15)
            var meshesToFade: Array[MeshInstance3D] = []
            for nextMesh in Utils.get_children_of_type(deleteOnSolved, MeshInstance3D):
                if nextMesh is MeshInstance3D:
                    if nextMesh.material_override != null:
                        nextMesh.material_override = nextMesh.material_override.duplicate()
                    meshesToFade.append(nextMesh)
            wallTweener = create_tween()
            wallTweener.set_trans(Tween.TRANS_SINE)
            wallTweener.tween_method(fade_out_meshes.bind(meshesToFade), 1.0, 0.0, 0.15)
            wallTweener.tween_callback(func ():
                deleteOnSolved.queue_free()
                tutorialPopup.hide_popup()
                queue_free()
            )

func on_body_entered(_other: Node3D) -> void:
    if _other == trackingObject:
        solverInside = true

func on_body_exited(_other: Node3D) -> void:
    if _other == trackingObject:
        solverInside = false

func fade_out_meshes(_transparency: float, _meshes: Array[MeshInstance3D]) -> void:
    for nextMesh: MeshInstance3D in _meshes:
        nextMesh.material_override.albedo_color = Color(1.0,1.0,1.0,_transparency)
