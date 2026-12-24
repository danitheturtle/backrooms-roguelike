class_name DebugOverlay
extends MarginContainer

@export var photoContainerFoldableScene: PackedScene
@export var foldablesWrapper: VBoxContainer

func _ready() -> void:
    SignalBus.goto_overlay_menu.connect(on_goto_overlay_menu)
    
func on_goto_overlay_menu(_type: Const.OverlayType) -> void:
    if _type == Const.OverlayType.DEBUG:
        # get all children of foldablesWrapper
        var foldablesDict: Dictionary[int, PhotoContainerFoldable] = {}
        var existingFoldables := foldablesWrapper.get_children()
        for nextExistingFoldable in existingFoldables:
            if nextExistingFoldable is PhotoContainerFoldable:
                foldablesDict.set(nextExistingFoldable.containerID, nextExistingFoldable)
        for nextContainerID: int in SaveManager.save.containers.keys():
            if foldablesDict.has(nextContainerID): continue
            var newFoldable: PhotoContainerFoldable = photoContainerFoldableScene.instantiate()
            newFoldable.containerID = nextContainerID
            newFoldable.title = "Container " + str(nextContainerID)
            foldablesWrapper.add_child(newFoldable)
            foldablesDict.set(nextContainerID, newFoldable)
        for nextFoldable in foldablesDict.values():
            nextFoldable.reload_container_data()
    else:
        pass
