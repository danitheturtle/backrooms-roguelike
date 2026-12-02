class_name RoomGeneratorMetadata

var connectorSampler: PackedFloat32Array = PackedFloat32Array()

var connectorCardinalIndices: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
var connectorCardinalSamplers: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]

func map_connector_set(normal: Const.CardinalDirection) -> int:
    if normal <= Const.CardinalDirection.XNEG:
        return 0
    elif normal == Const.CardinalDirection.YNEG:
        return 1
    else:
        return 2

func map_opposing_set(normal: Const.CardinalDirection) -> int:
    if normal <= Const.CardinalDirection.XNEG:
        return 0
    elif normal == Const.CardinalDirection.YNEG:
        return 2
    else:
        return 1
