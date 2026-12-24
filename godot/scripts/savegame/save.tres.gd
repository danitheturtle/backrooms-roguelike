class_name Save
extends Resource

@export var sid: int = 1
@export var gameVersion: String = Const.GAME_VERSION
@export var customName: String = "slot"
@export var runs: Array[Run] = []
## dictionary of photo containers used in the savegame - either film canisters or sd cards
@export var containers: Dictionary[int,PhotoContainer] = {}
@export var activeContainerID: int = -1
## photos the player has chosen to save but not use for run scoring. part of other game systems
@export var savedPhotos: Dictionary[String,PhotoMetadata] = {}
## per-save unique ID incrementor for photos
@export var photoCounter: int = 0
@export var exitsFound: Array = []
@export var playTime: float = 0.0
@export var createdTime: float = 0.0
@export var lastSavedTime: float = 0.0

var totalScore: int:
    get:
        var scoreValue: int = 0
        for nextRun in runs:
            scoreValue += nextRun.score
        return scoreValue

var currentRun: Run:
    get:
        if runs.size() == 0: return null
        return runs[runs.size() - 1]

var currentContainer: PhotoContainer:
    get:
        if activeContainerID == -1: return null
        return containers[activeContainerID]

var nextPhotoID: int:
    get:
        photoCounter += 1
        return photoCounter

func get_save_stats() -> SaveStats:
    var stats := SaveStats.new()
    stats.sid = sid
    stats.customName = customName
    stats.runCount = runs.size()
    stats.totalScore = totalScore
    stats.playTime = playTime
    stats.lastSavedTime = lastSavedTime
    stats.gameVersion = gameVersion
    return stats
