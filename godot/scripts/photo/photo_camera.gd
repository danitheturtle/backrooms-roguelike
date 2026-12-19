class_name PhotoCamera
extends Camera3D

# camera equations from https://cameramathcalc.com/depth-of-field-calculator/

# all camera units are in mm

## 35mm film by default
const sensorSize: int = 35
const circleOfConfusion: float = 0.029

## currently attached lens
@export var lens: Lens

var currentFocalLength: int:
    set(_nextLength):
        currentFocalLength = clampi(_nextLength, lens.focalLengthMin, lens.focalLengthMax)
        fov = 100.0 * 2.0 * atan(sensorSize / (2.0 * currentFocalLength))
var currentFStop: float
var currentFocusDistance: int:
    set(_nextDistance):
        currentFocusDistance = clampi(_nextDistance, lens.focusDistanceMin, lens.focusDistanceMax)

var hyperfocalDistance: float:
    get: return ((currentFocalLength * currentFocalLength) / (currentFStop * circleOfConfusion)) + currentFocalLength

var nearLimit: float:
    get: return 0.001 * (currentFocusDistance * (hyperfocalDistance - currentFocalLength)) / (hyperfocalDistance + currentFocusDistance - 2 * currentFocusDistance)

var farLimit: float:
    get:
        # far plane at infinity, but game engines don't like that
        if hyperfocalDistance - currentFocusDistance <= 0.0:
            return 999.0
        return 0.001 * (currentFocusDistance * (hyperfocalDistance - currentFocalLength)) / (hyperfocalDistance - currentFocusDistance)

var depthOfField: float:
    get: return farLimit - nearLimit

func _ready() -> void:
    # update properties
    currentFocalLength = lens.focalLengthMin
    currentFStop = lens.fStops[0]
    currentFocusDistance = lens.focusDistanceMin
    attributes = CameraAttributesPractical.new()
    attributes.dof_blur_far_enabled = true
    attributes.dof_blur_far_distance = farLimit
    attributes.dof_blur_far_transition = depthOfField
    attributes.dof_blur_near_enabled = true
    attributes.dof_blur_near_distance = nearLimit
    attributes.dof_blur_near_transition = depthOfField
    attributes.dof_blur_amount = 0.13
