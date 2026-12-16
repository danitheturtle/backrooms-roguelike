extends ObjectPlacementPuzzle

const INCORRECT_ROTATION_TIMEOUT = 3.5

@export var tutorialPopup: PopupForArea = null

var incorrectRotationTimer: float = INCORRECT_ROTATION_TIMEOUT
var hintedPlayer: bool = false

func process_partial_solution(_delta: float) -> void:
    incorrectRotationTimer -= _delta
    if incorrectRotationTimer <= 0.0 && !hintedPlayer:
        hintedPlayer = true
        # TODO localization
        tutorialPopup.update_popup_text("Almost! Orientation is just as important as position.")

func on_solved() -> void:
    tutorialPopup.hide_popup()
    super.on_solved()
