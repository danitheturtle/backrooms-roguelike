class_name Run
extends Resource

@export var runSeed: int = 0

#region Post-Run
@export var photos: Dictionary[String, PhotoMetadata]
#endregion

var score: int:
    get: return 0
