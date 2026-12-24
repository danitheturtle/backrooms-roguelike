@tool
extends Node

func is_vertical(direction: Const.CardinalDirection) -> bool:
    return direction == Const.CardinalDirection.YPOS or direction == Const.CardinalDirection.YNEG

func horizontal_rotatei(direction: Const.CardinalDirection, voxelPos: Vector3i) -> Vector3i:
    match direction:
        Const.CardinalDirection.XPOS:
            return Vector3i(-voxelPos.z, voxelPos.y, voxelPos.x)
        Const.CardinalDirection.ZPOS:
            return Vector3i(-voxelPos.x, voxelPos.y, -voxelPos.z)
        Const.CardinalDirection.XNEG:
            return Vector3i(voxelPos.z, voxelPos.y, -voxelPos.x)
        _:
            return voxelPos

func horizontal_transform(direction: Const.CardinalDirection, worldOrigin: Vector3) -> Transform3D:
    match direction:
        Const.CardinalDirection.XPOS:
            return Transform3D(Vector3.BACK, Vector3.UP, Vector3.LEFT, worldOrigin)
        Const.CardinalDirection.ZPOS:
            return Transform3D(Vector3.LEFT, Vector3.UP, Vector3.FORWARD, worldOrigin)
        Const.CardinalDirection.XNEG:
            return Transform3D(Vector3.FORWARD, Vector3.UP, Vector3.RIGHT, worldOrigin)
        _:
            return Transform3D(Vector3.RIGHT, Vector3.UP, Vector3.BACK, worldOrigin)

func horizontal_oppose(roomNormal: Const.CardinalDirection, curConnectorDefNormal: Const.CardinalDirection, newConnectorDefNormal: Const.CardinalDirection) -> Const.CardinalDirection:
    return ((roomNormal + curConnectorDefNormal + 6 - newConnectorDefNormal) % 4) as Const.CardinalDirection

## Normalize a value in a range to 0.0-1.0
func normf(_value: float, _rangeStart: float, _rangeEnd: float) -> float:
    return (_value - _rangeStart) / (_rangeEnd - _rangeStart)

## cubic ease in out. _x is 0.0 to 1.0
func ease_in_out_cubic(_x: float) -> float:
    if (_x < 0.5):
        return 4 * _x * _x * _x
    else:
        return 1 - ((-2 * _x + 2) ** 3) / 2

## compare two floats with a given precision
func equalsf(_a: float, _b: float, _epsilon: float = 0.001) -> bool:
    return _a + _epsilon >= _b && _a - _epsilon <= _b

## compare two vectors with a given precision
func equalsv(_a: Vector3, _b: Vector3, _epsilon: float = 0.001) -> bool:
    var xTest = Utils.equalsf(_a.x, _b.x, _epsilon)
    var yTest = Utils.equalsf(_a.y, _b.y, _epsilon)
    var zTest = Utils.equalsf(_a.z, _b.z, _epsilon)
    return xTest && yTest && zTest

## get 2d index in a 1d array given a width
func coord_index(_x: int, _y: int, _width: int):
    return _x + (_y * _width)

## as opposed to default implementation only returns true with overlap greater than epsilon
func rect_intersectsf(_rect1: Rect2, _rect2: Rect2, _epsilon: float = 0.001) -> bool:
    var _test1 = _rect1.position.x + _epsilon < _rect2.end.x
    var _test2 = _rect1.end.x - _epsilon > _rect2.position.x
    var _test3 = _rect1.position.y + _epsilon < _rect2.end.y
    var _test4 = _rect1.end.y - _epsilon > _rect2.position.y
    return _test1 && _test2 && _test3 && _test4

## calls a callback after _timeout seconds with self-cleanup. returns timer ref. works like javascript
func set_timeout(_callback: Callable, _timeout: float) -> Timer:
    var timeoutTimer = Timer.new()
    timeoutTimer.wait_time = _timeout
    timeoutTimer.one_shot = true
    timeoutTimer.autostart = true
    var callbackWithCleanup := func callback_with_cleanup() -> void:
        _callback.call()
        timeoutTimer.queue_free()
    timeoutTimer.timeout.connect(callbackWithCleanup)
    get_tree().root.add_child(timeoutTimer)
    return timeoutTimer

## Checks if version is newer than an oldest compatible version
func is_version_valid(_oldestCompatibleVersion: Array[int], _version: String) -> bool:
    var versionSplit := _version.split(".", false)
    if versionSplit.size() == 0: return false
    var versionNumbers: Array[int] = []
    for nextNum: String in versionSplit:
        versionNumbers.append(int(nextNum))
    if versionNumbers[0] > _oldestCompatibleVersion[0]:
        return true
    elif versionNumbers[0] == _oldestCompatibleVersion[0]:
        if versionNumbers[1] > _oldestCompatibleVersion[1]:
            return true
        elif versionNumbers[1] == _oldestCompatibleVersion[1]:
            if versionNumbers[2] >= _oldestCompatibleVersion[2]:
                return true
    return false

## checks if node is in any of the groups listed
func is_in_any_group(_node: Node, _groupList: Array[String]) -> bool:
    if _node == null: return false
    for nextGroup in _groupList:
        if _node.is_in_group(nextGroup):
            return true
    return false

## gets first unused integer ID in dictionary
func first_empty_id(_dict: Dictionary) -> int:
    var emptyID: int = 1
    if _dict.size() < emptyID: return emptyID
    if not _dict.keys()[0] is int: return emptyID
    while _dict.has(emptyID):
        emptyID += 1
    return emptyID

#region Voxel coordinates
func world_to_chunk(world_pos: Vector3) -> Vector3i:
    return Vector3i((world_pos / Const.CHUNK_WORLD_SIDE_LEN).floor())

func world_to_voxel(world_pos: Vector3) -> Vector3i:
    return Vector3i((world_pos / Const.VOXEL).round())

func voxel_to_chunk(voxel_pos: Vector3i) -> Vector3i:
    @warning_ignore("integer_division")
    return voxel_pos / Const.CHUNK_VOXEL_SIDE_LEN

func voxel_to_world(voxel_pos: Vector3i) -> Vector3:
    return Vector3(voxel_pos * Const.VOXEL)

func chunk_to_world(chunk_pos: Vector3i) -> Vector3:
    return Vector3(chunk_pos * Const.CHUNK_WORLD_SIDE_LEN)

func chunk_to_voxel(chunk_pos: Vector3i) -> Vector3i:
    return chunk_pos * Const.CHUNK_VOXEL_SIDE_LEN
#endregion

#region Typesafe Tree-Traversing Getters
## gets self or first found child of given type
func get_self_or_child_of_type(_selfNode: Node, _type: Variant, _recursive: bool = false):
    if is_instance_of(_selfNode, _type):
        return _selfNode
    else:
        return get_child_of_type(_selfNode, _type, _recursive)

## gets first found child of given type
func get_child_of_type(_parentNode: Node, _type: Variant, _recursive: bool = false):
    var allChildren = _parentNode.get_children(true) if !_recursive else _parentNode.find_children("*")
    if allChildren.size() == 0: return null
    for nextChild in allChildren:
        if is_instance_of(nextChild, _type):
            return nextChild

## gets all children of node that are a given type
func get_children_of_type(_parentNode: Node, _type: Variant, _recursive: bool = false):
    var foundChildren = []
    var allChildren = _parentNode.get_children(true) if !_recursive else _parentNode.find_children("*")
    if allChildren.size() == 0: return foundChildren
    for nextChild in allChildren:
        if is_instance_of(nextChild, _type):
            foundChildren.append(nextChild)
    return foundChildren

## gets first parent of given type, or null
func get_parent_of_type(_childNode: Node, _type: Variant):
    if _childNode == null: return null
    var parentNode = _childNode.get_parent()
    if !is_instance_of(parentNode, _type):
        if parentNode == null: return null
        return get_parent_of_type(parentNode, _type)
    else:
        return parentNode

## gets all children of node in given group
func get_children_in_group(_parentNode: Node, _groupName: String, _recursive: bool = false):
    var foundChildren = []
    var allChildren = _parentNode.find_children("*", "", _recursive)
    if allChildren.size() == 0: return foundChildren
    for nextChild in allChildren:
        if nextChild.is_in_group(_groupName):
            foundChildren.append(nextChild)
    return foundChildren
#endregion

#region Materials and Surfaces
func get_materials_on_mesh(_mesh: MeshInstance3D) -> Array[Material]:
    var totalSurfaces = _mesh.mesh.get_surface_count()
    var activeMaterials: Array[Material] = []
    for surfaceIndex in totalSurfaces:
        var nextMaterial: Material = _mesh.get_active_material(surfaceIndex)
        activeMaterials.append(nextMaterial)
    return activeMaterials

func get_surface_overrides_on_mesh(_mesh: MeshInstance3D) -> Array[Material]:
    var totalSurfaces = _mesh.mesh.get_surface_count()
    var surfaceOverrides: Array[Material] = []
    for surfaceIndex in totalSurfaces:
        var nextMaterial: Material = _mesh.get_surface_override_material(surfaceIndex)
        surfaceOverrides.append(nextMaterial)
    return surfaceOverrides

func apply_surface_overrides(_mesh: MeshInstance3D, _materials: Array[Material]) -> void:
    if _mesh == null: return
    for surfaceIndex in _mesh.mesh.get_surface_count():
        var activeSurfaceOverride = _mesh.get_surface_override_material(surfaceIndex)
        if activeSurfaceOverride != _materials[surfaceIndex]:
            _mesh.set_surface_override_material(surfaceIndex, _materials[surfaceIndex])
#endregion

#region File I/O
func load_or_create_config(_file: ConfigFile, _filepath: String) -> Error:
    var loadError = _file.load(_filepath)
    if loadError != OK:
        var saveError: Error = _file.save(_filepath)
        return saveError
    else:
        return loadError

func read_first_line_json(_filepath: String) -> Dictionary:
    var openedFile := FileAccess.open(_filepath, FileAccess.READ)
    var unparsedString = openedFile.get_line()
    openedFile.close()
    var jsonParser = JSON.new()
    var parseResult = jsonParser.parse(unparsedString)
    if parseResult != OK:
        push_error("JSON Parse Error: ", jsonParser.get_error_message(), " in ", unparsedString, " at line ", jsonParser.get_error_line())
        return {}
    return jsonParser.data

func remove_dir_recursive(_dirPath: String) -> Error:
    var filesInDir := DirAccess.get_files_at(_dirPath)
    var dirsInDir := DirAccess.get_directories_at(_dirPath)
    for nextDirName in dirsInDir:
        var nextDirPath = _dirPath + "/" + nextDirName
        var recursiveCallResult = remove_dir_recursive(nextDirPath)
        if recursiveCallResult != Error.OK:
            push_warning("Error recursively deleting directory ", nextDirPath, " ", recursiveCallResult)
            return recursiveCallResult
    for nextFileName in filesInDir:
        var nextFilePath = _dirPath + "/" + nextFileName
        var removeFileResult = DirAccess.remove_absolute(nextFilePath)
        if removeFileResult != Error.OK:
            push_warning("Error recursively deleting directory ", nextFilePath, " ", removeFileResult)
            return removeFileResult
    var dirRemoveResult = DirAccess.remove_absolute(_dirPath)
    if dirRemoveResult != Error.OK:
        push_warning("Error recursively deleting directory ", _dirPath, " ", dirRemoveResult)
    return dirRemoveResult
#endregion

#region Debug Drawing - designed to be called every frame
var drawn_lines: Dictionary[StringName, MeshInstance3D] = {}
## Draws a debug line from start to end in worldspace using a capsule mesh
func draw_line(_id: StringName, _start: Vector3, _end: Vector3, _color: Color, _radius: float = 0.01) -> void:
    if !OS.is_debug_build(): return
    var start_to_end: Vector3 = _end - _start
    var length: float = start_to_end.length()
    if is_zero_approx(length): return
    var dir: Vector3 = start_to_end / length
    var middle: Vector3 = _start + start_to_end / 2.0
    if !drawn_lines.has(_id):
        var new_line: MeshInstance3D = MeshInstance3D.new()
        new_line.transform.origin = middle
        new_line.quaternion = Quaternion(Vector3.UP, dir)
        new_line.mesh = CapsuleMesh.new()
        new_line.mesh.radial_segments = 8
        new_line.mesh.radius = _radius
        new_line.mesh.height = length
        new_line.material_override = StandardMaterial3D.new()
        new_line.material_override.albedo_color = _color
        new_line.material_override.emission_enabled = true
        new_line.material_override.emission = _color
        drawn_lines.set(_id, new_line)
        get_tree().root.add_child(new_line)
    else:
        var modified_line: MeshInstance3D = drawn_lines.get(_id)
        modified_line.transform.origin = middle
        modified_line.mesh.height = length
        modified_line.transform.basis.y = dir
        modified_line.material_override.albedo_color = _color

## Wrapper method for draw_line. Draws line from _pos to _pos + _vector
func draw_vector(_id: StringName, _pos: Vector3, _vector: Vector3, _color: Color = Color.AQUA, _radius: float = 0.001) -> void:
    if !OS.is_debug_build(): return
    draw_line(_id, _pos, _pos + _vector, _color)

var drawn_points: Dictionary[StringName, MeshInstance3D] = {}
## Render a sphere at a position
func draw_point(_id: StringName, _pos: Vector3, _color: Color = Color.AQUA, _radius: float = 0.05) -> void:
    if !OS.is_debug_build(): return
    if !drawn_points.has(_id):
        var new_point: MeshInstance3D = MeshInstance3D.new()
        new_point.transform.origin = _pos
        new_point.mesh = SphereMesh.new()
        new_point.mesh.radius = _radius
        new_point.mesh.height = _radius * 2.0
        new_point.material_override = StandardMaterial3D.new()
        new_point.material_override.albedo_color = _color
        new_point.material_override.emission_enabled = true
        new_point.material_override.emission = _color
        drawn_points.set(_id, new_point)
        get_tree().root.add_child(new_point)
    else:
        var modified_point: MeshInstance3D = drawn_points.get(_id)
        modified_point.transform.origin = _pos
        modified_point.mesh.radius = _radius
        modified_point.mesh.height = _radius * 2.0
        modified_point.material_override.albedo_color = _color

## Call on exit to clean up debug draw meshes
func cleanup_draws() -> void:
    for next_line: MeshInstance3D in drawn_lines.values(): if is_instance_valid(next_line): next_line.queue_free()
    for next_point: MeshInstance3D in drawn_points.values(): if is_instance_valid(next_point): next_point.queue_free()
#endregion
