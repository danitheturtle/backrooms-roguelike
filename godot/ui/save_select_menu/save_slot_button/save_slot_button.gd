extends Button
class_name SaveSlotButton

var data: SaveStats = null
var hydrated = false

@export var saveNameLabel: Label
@export var saveScoreLabel: Label
@export var runCountLabel: Label
@export var playTimeLabel: Label
@export var gameVersionLabel: Label
@export var lastSavedTimeLabel: Label
@export var oldVersionColorRect: ColorRect
@export var eraseSaveButton: TextureButton

func _ready() -> void:
    pressed.connect(on_save_slot_pressed)
    eraseSaveButton.pressed.connect(on_erase_save_pressed)

func hydrate(_data: SaveStats):
    data = _data
    saveNameLabel.text = _data.customName
    if !Utils.is_version_valid(SaveManager.oldestCompatibleSaveVersion, _data.gameVersion):
        oldVersionColorRect.show()
        disabled = true
    saveScoreLabel.text = "Score: " + str(_data.totalScore)
    runCountLabel.text = "Runs: " + str(_data.runCount)
    playTimeLabel.text = "Playtime: " + str(_data.playTime)
    lastSavedTimeLabel.text = "Saved: " + str(_data.lastSavedTime)
    gameVersionLabel.text = "Game Version: " + str(_data.gameVersion)
    hydrated = true

func on_save_slot_pressed() -> void:
    if !hydrated || disabled: return
    SignalBus.game_loaded.emit(data.sid)

func on_erase_save_pressed() -> void:
    SaveManager.erase_slot(data.sid)
    SaveManager.load_stats_for_saves_on_disk()
    queue_free()
