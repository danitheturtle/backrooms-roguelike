class_name PhotoCamera
extends Camera3D

const blurAmount: float = 0.13

# all camera units are in mm
# camera equations from https://cameramathcalc.com/depth-of-field-calculator/

## 35mm film by default
const sensorSize: int = 35
const circleOfConfusion: float = 0.029
const aspectRatio: float = 1.3333

@export var flashBulb: SpotLight3D
@export var finderBulb: SpotLight3D
## currently attached lens
@export var lens: Lens

var photographing: bool
var flashEnabled: bool:
    set(_nextVal):
        flashEnabled = _nextVal
        if _nextVal:
            finderBulb.show()
        else:
            finderBulb.hide()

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

# get-only properties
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
    get: return 2.0*max(farLimit - nearLimit, 1.0)

func _ready() -> void:
    focalLength = lens.focalLengthMin
    fStopIndex = 2
    focusDistance = lens.focusDistanceMax
    photographing = false
    flashEnabled = true
    attributes = CameraAttributesPractical.new()
    attributes.dof_blur_far_enabled = true
    attributes.dof_blur_near_enabled = true
    attributes.dof_blur_amount = 0.13
    update_camera_attributes()

func take_photo() -> void:
    if photographing: return
    photographing = true
    if flashEnabled:
        finderBulb.hide()
        flashBulb.show()
        Utils.set_timeout(func ():
            photographing = false
            finderBulb.show()
            flashBulb.hide()
        , 0.5)
    await RenderingServer.frame_post_draw
    var photo: Image = get_viewport().get_texture().get_image()
    var compressedPhoto: PortableCompressedTexture2D = PortableCompressedTexture2D.new()
    var photoMetadata: PhotoMetadata = get_photo_metadata()

func update_camera_attributes() -> void:
    fov = 100.0 * 2.0 * atan(sensorSize / (2.0 * focalLength))
    attributes.dof_blur_far_distance = farLimit
    attributes.dof_blur_near_distance = nearLimit
    attributes.dof_blur_far_transition = depthOfField
    attributes.dof_blur_near_transition = depthOfField

func zoom_in(_step: int) -> void:
    focalLength = focalLength + _step

func zoom_out(_step: int) -> void:
    focalLength = focalLength - _step

# TODO logarithmic focus scale
func focus_further(_step: int) -> void:
    focusDistance = focusDistance + _step

func focus_closer(_step: int) -> void:
    focusDistance = focusDistance - _step

func increment_fstop(_step: int) -> void:
    fStopIndex = fStopIndex + _step

func decrement_fstop(_step: int) -> void:
    fStopIndex = fStopIndex - _step

func get_photo_metadata() -> PhotoMetadata:
    var meta := PhotoMetadata.new()
    meta.aspectRatio = aspectRatio
    meta.farLimit = farLimit
    meta.nearLimit = nearLimit
    meta.depthOfField = depthOfField
    meta.fov = fov
    meta.flashEnabled = false
    meta.transform = Transform3D(global_transform)
    return meta
