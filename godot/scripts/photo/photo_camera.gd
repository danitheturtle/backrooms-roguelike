class_name PhotoCamera
extends Camera3D

const blurAmount: float = 0.13

# all camera units are in mm
# camera equations from https://cameramathcalc.com/depth-of-field-calculator/

## 35mm film by default
const sensorSize: int = 35
const circleOfConfusion: float = 0.029

## currently attached lens
@export var lens: Lens

var focalLength: int:
    set(_nextLength):
        focalLength = clampi(_nextLength, lens.focalLengthMin, lens.focalLengthMax)
        if attributes != null: update_camera_attributes()

var fStopIndex: int:
    set(_nextIndex):
        fStopIndex = clampi(_nextIndex, 0, lens.fStops.size()-1)
        if attributes != null: update_camera_attributes()

var focusDistance: int:
    set(_nextDistance):
        focusDistance = clampi(_nextDistance, lens.focusDistanceMin, lens.focusDistanceMax)
        if attributes != null: update_camera_attributes()

# get-only
var fStop: float:
    get: return lens.fStops[fStopIndex]

var hyperfocalDistance: float:
    get: return ((focalLength * focalLength) / (fStop * circleOfConfusion)) + focalLength

var nearLimit: float:
    get: return 0.001 * (focusDistance * (hyperfocalDistance - focalLength)) / (hyperfocalDistance + focusDistance - 2 * focalLength)

var farLimit: float:
    get:
        # far plane at infinity, but game engines don't like that
        if hyperfocalDistance - focusDistance <= 0.0:
            return 100.0
        return 0.001 * (focusDistance * (hyperfocalDistance - focalLength)) / (hyperfocalDistance - focusDistance)

var depthOfField: float:
    get: return farLimit - nearLimit

func _ready() -> void:
    focalLength = lens.focalLengthMin
    fStopIndex = 2
    focusDistance = lens.focusDistanceMax
    attributes = CameraAttributesPractical.new()
    attributes.dof_blur_far_enabled = true
    attributes.dof_blur_near_enabled = true
    attributes.dof_blur_amount = 0.13
    update_camera_attributes()

func update_camera_attributes() -> void:
    fov = 100.0 * 2.0 * atan(sensorSize / (2.0 * focalLength))
    attributes.dof_blur_far_distance = farLimit
    attributes.dof_blur_near_distance = nearLimit
    attributes.dof_blur_far_transition = depthOfField
    attributes.dof_blur_near_transition = depthOfField
