extends TextureButton

func _ready() -> void:
    pressed.connect(on_pressed)

func on_pressed() -> void:
    SignalBus.player_action_switched.emit(Player.PlayerAction.FILM_CAMERA)
