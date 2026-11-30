@tool
class_name RoomL0Hallway
extends Room

@export var voxelStartLength: int = 4
@export_range(2,32,1, "prefer_slider", "or_greater") var voxelLength: int = voxelStartLength: set = set_voxel_length
@export_group("Refs")
@export var wallConnectorXPos: WallConnector
@export var wallConnectorXNeg: WallConnector
@export var resizableFloor: ResizableFloor
@export var resizableCeiling: ResizableCeiling
@export var resizableWallZPos: ResizableWall
@export var resizableWallZNeg: ResizableWall
@export var boundsAABB: CollisionShape3D

func set_voxel_length(val: int) -> void:
    voxelLength = val
    if !is_instance_valid(resizableFloor): return
    resizableFloor.voxelWidth = val
    resizableCeiling.voxelWidth = val
    resizableWallZPos.voxelWidth = val
    resizableWallZNeg.voxelWidth = val
    var globalLength = float(val) * Const.VOXEL
    boundsAABB.shape.size.x = globalLength
    wallConnectorXPos.transform.origin.x = globalLength / 2.0
    wallConnectorXNeg.transform.origin.x = -globalLength / 2.0

func get_dynamics_for_index(index: int) -> Dictionary[StringName, Variant]:
    return {
        &"voxelLength": voxelStartLength + ((index * 2) * index)
    }

#func shuffle() -> void:
    # TODO spawn lights
