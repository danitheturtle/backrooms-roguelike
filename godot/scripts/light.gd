@tool
extends Node3D
class_name Light

@export var lightOn: bool = true: set = set_light_on
@export_range(10.0,100.0,1.0) var fadeDistance: float = 25.0: set = set_fade_distance

@export_group("Refs")
@export var lightMesh: MeshInstance3D
@export var primary: Light3D
@export var bounce: Light3D
@export var onMaterial: BaseMaterial3D
@export var offMaterial: BaseMaterial3D

@export_group("Primary Spotlight")
@export var primaryEnabled: bool = true: set = set_primary_enabled
@export_color_no_alpha var lightColor: Color = Const.YELLOW_LIGHT_DEFAULT: set = set_light_color
@export_range(0.1, 10.0, 0.1) var primaryIntensity: float = 4.0: set = set_primary_intensity
@export_range(3.0,25.0,0.5) var primaryRange: float = 7.5: set = set_primary_range
@export var primaryOffset: Vector3 = Vector3(0.375,-0.01,-0.375): set = set_primary_offset
@export var castShadows: bool = true: set = set_cast_shadows
@export_range(0.005,0.5,0.005) var shadowBias: float = 0.075: set = set_shadow_bias

@export_group("Bounce Omni")
@export var bounceEnabled: bool = true: set = set_bounce_enabled
@export_color_no_alpha var bounceColor: Color = Const.YELLOW_LIGHT_DEFAULT_BOUNCE: set = set_bounce_color
@export_range(0.01, 2.5, 0.01, "or_greater") var bounceIntensity: float = 0.5: set = set_bounce_intensity
@export_range(0.01, 1.5, 0.01) var bounceAttenuation: float = 1.15: set = set_bounce_attenuation
@export_range(3.0,30.0,0.5) var bounceRange: float = 9.0: set = set_bounce_range
@export var bounceOffset: Vector3 = Vector3(0.375,-0.6,-0.375): set = set_bounce_offset

var lessIntenseEmissionMaterial: BaseMaterial3D

func _ready() -> void:
    if primary == null:
        primaryEnabled = false
    if bounce == null:
        bounceEnabled = false
    set_light_on(lightOn)
    set_fade_distance(fadeDistance)
    set_primary_enabled(primaryEnabled)
    set_light_color(lightColor)
    set_primary_intensity(primaryIntensity)
    set_primary_range(primaryRange)
    set_primary_offset(primaryOffset)
    set_cast_shadows(castShadows)
    set_shadow_bias(shadowBias)
    set_bounce_enabled(bounceEnabled)
    set_bounce_color(bounceColor)
    set_bounce_intensity(bounceIntensity)
    set_bounce_attenuation(bounceAttenuation)
    set_bounce_range(bounceRange)
    set_bounce_offset(bounceOffset)
    if !Engine.is_editor_hint():
        if !primaryEnabled: primary.queue_free()
        if !bounceEnabled: bounce.queue_free()

func set_light_on(newValue: bool) -> void:
    lightOn = newValue
    if lightMesh == null: return
    if newValue:
        lightMesh.material_override = onMaterial
    else:
        lightMesh.material_override = offMaterial
    if primaryEnabled && primary != null:
        if newValue:
            primary.show()
        else:
            primary.hide()
    if bounceEnabled && bounce != null:
        if newValue:
            bounce.show()
        else:
            bounce.hide()

func set_fade_distance(newValue: float) -> void:
    fadeDistance = newValue
    if primary == null: return
    if bounce == null: return
    primary.distance_fade_begin = newValue
    primary.distance_fade_shadow = newValue
    bounce.distance_fade_begin = newValue
    bounce.distance_fade_shadow = newValue

func set_primary_enabled(newValue: bool) -> void:
    if primary == null: 
        primaryEnabled = false
        return
    primaryEnabled = newValue
    if newValue:
        if lightOn: primary.show()
        primary.process_mode = Node.PROCESS_MODE_INHERIT
    else:
        primary.hide()
        primary.process_mode = Node.PROCESS_MODE_DISABLED

func set_light_color(newValue: Color) -> void:
    var oldLightColor = lightColor
    lightColor = newValue
    if primaryEnabled && primary != null:
        primary.light_color = newValue
    if bounceColor == Color.WHITE or bounceColor == oldLightColor:
        set_bounce_color(newValue)

func set_primary_intensity(newValue: float) -> void:
    primaryIntensity = newValue
    if primary == null: return
    primary.light_energy = newValue
    if !lightOn: return
    if newValue < 3.0:
        if lessIntenseEmissionMaterial == null:
            lessIntenseEmissionMaterial = onMaterial.duplicate()
        lessIntenseEmissionMaterial.emission_energy_multiplier = minf(1.0, newValue / 4.0)
        lightMesh.material_override = lessIntenseEmissionMaterial
    else:
        lightMesh.material_override = onMaterial

func set_primary_range(newValue: float) -> void:
    primaryRange = newValue
    if primary == null: return
    if primary is SpotLight3D:
        primary.spot_range = newValue

func set_primary_offset(newValue: Vector3) -> void:
    primaryOffset = newValue
    if primary == null: return
    primary.position = newValue

func set_cast_shadows(newValue: bool) -> void:
    castShadows = newValue
    if primary == null: return
    primary.shadow_enabled = newValue

func set_shadow_bias(newValue: float) -> void:
    shadowBias = newValue
    if primary == null: return
    if primary is SpotLight3D:
        primary.shadow_bias = newValue

func set_bounce_enabled(newValue: bool) -> void:
    if bounce == null:
        bounceEnabled = false
        return
    bounceEnabled = newValue
    if newValue:
        if lightOn: bounce.show()
        primary.process_mode = Node.PROCESS_MODE_INHERIT
    else:
        bounce.hide()
        primary.process_mode = Node.PROCESS_MODE_DISABLED

func set_bounce_color(newValue: Color) -> void:
    bounceColor = newValue
    if bounceEnabled && bounce != null:
        bounce.light_color = newValue

func set_bounce_intensity(newValue: float) -> void:
    bounceIntensity = newValue
    if bounce == null: return
    bounce.light_energy = newValue

func set_bounce_attenuation(newValue: float) -> void:
    bounceAttenuation = newValue
    if bounce == null: return
    bounce.omni_attenuation = newValue

func set_bounce_range(newValue: float) -> void:
    bounceRange = newValue
    if bounce == null: return
    if bounce is OmniLight3D:
        bounce.omni_range = newValue

func set_bounce_offset(newValue: Vector3) -> void:
    bounceOffset = newValue
    if bounce == null: return
    bounce.position = newValue
