class_name Run
extends Resource

@export var runSeed: int = 0
@export var photos: Dictionary[String, PhotoMetadata]

var score: int:
    get: return 0
