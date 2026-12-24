class_name PhotoContainer
extends Resource

enum ContainerType { FILM_CANISTER, SD_CARD }

@export var cid: int = 0
@export var type: ContainerType = ContainerType.FILM_CANISTER
@export var photosMax: int = 24
@export var photosLeft: int = 24
@export var photos: Dictionary[String, PhotoMetadata]
