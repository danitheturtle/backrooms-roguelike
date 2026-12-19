class_name Lens
extends Resource

# unitless
@export var fStops: Array[float] = [2.8, 4.0, 5.6, 8.0, 11.0, 16.0, 22.0]

# all units in MM
@export var focalLengthMin: int = 50

@export var focalLengthMax: int = 120

@export var focusDistanceMin: int = 250

@export var focusDistanceMax: int = 100000
