extends Node

@export var puzzle: ObjectPlacementPuzzle

func _ready() -> void:
    if puzzle != null:
        puzzle.solved.connect(on_solved)

func on_solved() -> void:
    var meshesToFade: Array[MeshInstance3D] = []
    var originalAlbedos: Array[Color] = []
    for nextMesh in Utils.get_children_of_type(self, MeshInstance3D, true):
        if nextMesh is MeshInstance3D:
            if nextMesh.material_override != null:
                nextMesh.material_override = nextMesh.material_override.duplicate()
                originalAlbedos.append(nextMesh.material_override.albedo_color)
                meshesToFade.append(nextMesh)
    var fadeoutTweener = create_tween().bind_node(self)
    fadeoutTweener.set_trans(Tween.TRANS_SINE)
    fadeoutTweener.tween_method(fade_out_meshes.bind(meshesToFade, originalAlbedos), 1.0, 0.0, ObjectPlacementPuzzle.SNAP_TWEENER_LENGTH)
    fadeoutTweener.tween_callback(queue_free)

func fade_out_meshes(_transparency: float, _meshes: Array[MeshInstance3D], _originalAlbedos: Array[Color]) -> void:
    for index: int in _meshes.size():
        _meshes[index].material_override.albedo_color = Color(
            _originalAlbedos[index].r,
            _originalAlbedos[index].g,
            _originalAlbedos[index].b,
            _transparency
        )
