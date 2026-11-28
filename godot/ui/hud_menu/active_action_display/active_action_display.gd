extends MarginContainer

@export var holdActionHBox: HBoxContainer
@export var flashlightActionHBox: HBoxContainer
@export var ropeActionHBox: HBoxContainer
@export var ropeActionAmmoLabel: Label
@export var filmCameraActionHBox: HBoxContainer
@export var filmCameraAmmoLabel: Label

func _ready() -> void:
    SignalBus.player_action_switched.connect(on_player_action_switched)

func _process(_delta: float) -> void:
    if State.player != null:
        ropeActionAmmoLabel.text = str(snappedf(State.player.behaviors.rope.ammo, 0.25)) + "m"

func on_player_action_switched(_nextAction: Player.PlayerAction) -> void:
    match _nextAction:
        Player.PlayerAction.HOLD:
            flashlightActionHBox.hide()
            ropeActionHBox.hide()
            filmCameraActionHBox.hide()
            holdActionHBox.show()
        Player.PlayerAction.FLASHLIGHT:
            ropeActionHBox.hide()
            filmCameraActionHBox.hide()
            holdActionHBox.hide()
            flashlightActionHBox.show()
        Player.PlayerAction.ROPE:
            flashlightActionHBox.hide()
            filmCameraActionHBox.hide()
            holdActionHBox.hide()
            ropeActionHBox.show()
        Player.PlayerAction.FILM_CAMERA:
            flashlightActionHBox.hide()
            holdActionHBox.hide()
            ropeActionHBox.hide()
            filmCameraActionHBox.show()
