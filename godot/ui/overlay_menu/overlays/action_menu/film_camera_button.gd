extends TextureButton

func _ready() -> void:
    pressed.connect(on_pressed)

func on_pressed() -> void:
    State.player.action_switched.emit(Player.PlayerAction.FILM_CAMERA)
