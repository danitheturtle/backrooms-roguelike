@tool
class_name ConnectorEditorHelper

const DIMENSIONS_EPSILON = 0.002
var editorInterface = null
var room: Room
var connector: RoomConnector
var adjacentCollider: CollisionShape3D
var staticBody: StaticBody3D
var collider: CollisionShape3D
var mesh: MeshInstance3D

var editedPathToConnector: NodePath = ""
var isInSubRoom: bool

func _init(_connector: RoomConnector) -> void:
    if Engine.is_editor_hint():
        editorInterface = Engine.get_singleton("EditorInterface")
    else:
        return
    connector = _connector
    # connectors must always be editable relative to parent room for sizing props to work. enforce here
    var container: Node = connector.get_parent()
    if is_instance_valid(container):
        if !container.is_editable_instance(connector):
            container.set_editable_instance(connector, true)
            connector.set_display_folded(true)
            connector.emit_signal("script_changed")
    # wire up selection to always select parent
    editorInterface.get_selection().connect('selection_changed', on_selection_changed)
    # grab refs to relevant child nodes
    var allChildren := connector.get_children()
    for nextChild in allChildren:
        if nextChild is StaticBody3D:
            staticBody = nextChild
            collider = staticBody.get_child(0)
        elif nextChild is MeshInstance3D:
            mesh = nextChild
        elif nextChild is Area3D:
            adjacentCollider = nextChild.get_child(0)
    # grab info about room this connector is in
    room = Utils.get_parent_of_type(connector, Room)
    var editedRoot = editorInterface.get_edited_scene_root()
    isInSubRoom = room != editedRoot
    editedPathToConnector = editedRoot.get_path_to(connector, true)

func on_selection_changed():
    if connector.selectableChildren: return
    var editorSelection = editorInterface.get_selection()
    var selected = editorSelection.get_selected_nodes()
    if selected.size() == 1 && connector.is_ancestor_of(selected[0]):
        var selectedChild = selected[0]
        editorSelection.add_node(connector)
        editorSelection.remove_node(selectedChild)
        connector.set_display_folded(true)
        connector.emit_signal("script_changed")

func on_connector_ready() -> void:
    if connector.definition == null: connector.definition = ConnectorDefinition.new()
    if isInSubRoom && connector.definition.pathInRoom != editedPathToConnector:
        connector.definition = connector.definition.duplicate()
        connector.definition.pathInRoom = editedPathToConnector
    connector.voxelWidth = connector.voxelWidth
    connector.voxelHeight = connector.voxelHeight
    connector.voxelDepth = connector.voxelDepth

func update_connector_width(newValue: int, axis: StringName):
    var newWidth: float = float(newValue) * Const.VOXEL
    collider.shape.size[axis] = newWidth
    adjacentCollider.shape.size[axis] = newWidth
    mesh.mesh.size.x = newWidth + DIMENSIONS_EPSILON

func update_connector_height(newValue: int, axis: StringName):
    var newHeight: float = float(newValue) * Const.VOXEL
    collider.shape.size[axis] = newHeight
    adjacentCollider.shape.size[axis] = newHeight
    mesh.mesh.size.y = newHeight + DIMENSIONS_EPSILON

func update_connector_depth(newValue: float, axis: StringName):
    var newDepth: float = float(newValue) * Const.VOXEL
    mesh.position[axis] = newDepth
    collider.shape.size[axis] = abs(newDepth)
    collider.position[axis] = newDepth / 2.0

func update_connector_material_offset(newOffset: Vector2, normalAxis: StringName):
    if normalAxis == "z":
        mesh.position = Vector3(newOffset.x, newOffset.y, mesh.position.z)
        mesh.mesh.center_offset = Vector3(-newOffset.x, -newOffset.y, 0.0)
    else:
        mesh.position = Vector3(newOffset.x, mesh.position.y, newOffset.y)
        mesh.mesh.center_offset = Vector3(-newOffset.x, 0.0, -newOffset.y)

func bake_connector_definition() -> ConnectorDefinition:
    var definition: ConnectorDefinition = connector.definition
    if definition == null: return null
    definition.pathInRoom = editedPathToConnector
    # get transform that turns connector-local space into room-local space
    var relativeTransform: Transform3D = Transform3D()
    if isInSubRoom:
        var nextParentRoom = room
        while nextParentRoom != null:
            relativeTransform = nextParentRoom.transform * relativeTransform
            nextParentRoom = Utils.get_parent_of_type(nextParentRoom, Room)
    var connectorRelativeTransform = relativeTransform * connector.transform
    # bake props into definition. translate into room-local space
    var localCornerMin: Vector3
    var localCornerMax: Vector3
    var connectorNormal: Vector3
    if connector is WallConnector:
        var connectorSize = Vector2(adjacentCollider.shape.size.x, adjacentCollider.shape.size.y)
        connectorNormal = -connectorRelativeTransform.basis.z
        if Utils.equalsv(connectorNormal, Vector3.LEFT):
            definition.normal = Const.CardinalDirection.XNEG
        elif Utils.equalsv(connectorNormal, Vector3.RIGHT):
            definition.normal = Const.CardinalDirection.XPOS
        elif Utils.equalsv(connectorNormal, Vector3.FORWARD):
            definition.normal = Const.CardinalDirection.ZNEG
        elif Utils.equalsv(connectorNormal, Vector3.BACK):
            definition.normal = Const.CardinalDirection.ZPOS
        else:
            # TODO(Monica): Handle this as an error case
            assert(false, "connector has non-cardinal normal")
        localCornerMin = -0.5 * Vector3(connectorSize.x, connectorSize.y, 0.0)
        localCornerMax = 0.5 * Vector3(connectorSize.x, connectorSize.y, 0.0)
    else:
        var connectorSize = Vector2(adjacentCollider.shape.size.x, adjacentCollider.shape.size.z)
        if connector is CeilingConnector:
            definition.normal = Const.CardinalDirection.YNEG
            connectorNormal = Vector3.UP
        else:
            definition.normal = Const.CardinalDirection.YPOS
            connectorNormal = Vector3.DOWN
        localCornerMin = -0.5 * Vector3(connectorSize.x, 0.0, connectorSize.y)
        localCornerMax = 0.5 * Vector3(connectorSize.x, 0.0, connectorSize.y)
    var worldCornerMin: Vector3 = connectorRelativeTransform * localCornerMin
    var worldCornerMax: Vector3 = connectorRelativeTransform * localCornerMax
    definition.cornerMin = Utils.world_to_voxel(worldCornerMin)
    definition.cornerMax = Utils.world_to_voxel(worldCornerMax)
    assert(definition.cornerMin.x == definition.cornerMax.x || definition.cornerMin.y == definition.cornerMax.y || definition.cornerMin.z == definition.cornerMax.z, "non planar connection generated in room")
    var aabbStart = worldCornerMin + 0.25*connectorNormal
    var aabbEnd = worldCornerMax - 0.25*connectorNormal
    definition.aabb = AABB(aabbStart, aabbEnd - aabbStart).abs()
    # get dist to floor and borders ceiling
    # early out for floors; both values already known
    if definition.normal == Const.CardinalDirection.YPOS:
        definition.distFromFloor = 0.0
        definition.bordersCeiling = false
        return definition
    # use space state and ray cast
    var worldSize: Vector3 = worldCornerMax - worldCornerMin
    var spaceState := connector.get_world_3d().direct_space_state
    var castStartPos: Vector3
    # if this is a ceiling
    if definition.normal == Const.CardinalDirection.YNEG:
        definition.bordersCeiling = true
        castStartPos = worldCornerMin + worldSize * 0.5 - Vector3(0.0, connector.globalDepth, 0.0)
    else:
        var wallBottomCenter: Vector3 = worldCornerMin + Vector3(worldSize.x, 0.0, worldSize.z) * 0.5
        var wallTopCenter: Vector3 = wallBottomCenter + Vector3(0.0, worldSize.y, 0.0)
        var castOffset: Vector3 = connectorNormal * (connector.globalDepth + Const.MARGIN)
        castStartPos = wallBottomCenter - castOffset
        # point query for wall borders ceiling
        var atCeilingQuery = PhysicsPointQueryParameters3D.new()
        atCeilingQuery.position = wallTopCenter - castOffset + Vector3(0.0, Const.MARGIN, 0.0)
        atCeilingQuery.collision_mask = 0b00000000000000000010 # ceilings only
        var atCeilingQueryResult := spaceState.intersect_point(atCeilingQuery,1)
        definition.bordersCeiling = !atCeilingQueryResult.is_empty()
    var toFloorQuery = PhysicsRayQueryParameters3D.create(
        castStartPos,
        castStartPos - Vector3(0.0,100.0,0.0),
        0b00000000000000001000 # floors only
    )
    toFloorQuery.hit_back_faces = false
    var toFloorQueryResult := spaceState.intersect_ray(toFloorQuery)
    if !toFloorQueryResult.is_empty():
        definition.distFromFloor = castStartPos.y - toFloorQueryResult.position.y
    else:
        definition.distFromFloor = 0.0
    return definition
