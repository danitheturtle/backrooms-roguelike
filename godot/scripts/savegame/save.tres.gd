class_name Save
extends Resource

@export var sid: int = 1
@export var gameVersion: String = Const.GAME_VERSION
@export var customName: String = "slot"
@export var runs: Array[Run] = []
@export var exitsFound: Array = []
@export var playTime: float = 0.0
@export var createdTime: float = 0.0
@export var lastSavedTime: float = 0.0

var totalScore: int:
    get:
        var scoreValue = 0
        #for nextRun in runs:
            #for nextEvent in nextRun.scoreEvents:
                #scoreValue += nextEvent.value
        return scoreValue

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
