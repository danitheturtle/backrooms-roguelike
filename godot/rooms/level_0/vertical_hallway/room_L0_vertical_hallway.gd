@tool
class_name RoomL0VerticalHallway
extends Room

@export var voxelStartHeight: int = 4
@export_range(2,32,1, "prefer_slider", "or_greater") var voxelHeight: int = voxelStartHeight: set = set_voxel_height
@export_group("Refs")
@export var floorConnector: FloorConnector
@export var ceilingConnector: CeilingConnector
@export var resizableWallXNeg: ResizableWall
@export var resizableWallXPos: ResizableWall
@export var resizableWallZNeg: ResizableWall
@export var resizableWallZPos: ResizableWall
@export var boundsAABB: CollisionShape3D

func set_voxel_height(val: int) -> void:
    voxelHeight = val
    if !is_instance_valid(resizableWallXNeg): return
    resizableWallXNeg.voxelHeight = val
    resizableWallXPos.voxelHeight = val
    resizableWallZNeg.voxelHeight = val
    resizableWallZPos.voxelHeight = val
    var globalHeight = float(val) * Const.VOXEL
    boundsAABB.shape.size.y = globalHeight
    floorConnector.transform.origin.y = -globalHeight / 2.0
    ceilingConnector.transform.origin.y = globalHeight / 2.0

func get_dynamics_for_index(index: int) -> Dictionary[StringName, Variant]:
    return {
        &"voxelHeight": voxelStartHeight + ((index * 2) * index)
    }

#func shuffle() -> void:
    # TODO spawn lights
