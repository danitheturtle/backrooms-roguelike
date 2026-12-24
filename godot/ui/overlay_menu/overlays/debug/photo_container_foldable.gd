class_name PhotoContainerFoldable
extends FoldableContainer

@export var wrapper: HFlowContainer

var containerID: int

func reload_container_data() -> void:
    if !SaveManager.save.containers.has(containerID): return
    SaveManager.load_container_to_memory(containerID)
    var containers: Dictionary[int, PhotoContainer] = SaveManager.save.containers
    var thisContainer: PhotoContainer = containers[containerID]
    # ensure correct number of texture rects
    var texRects: Array[TextureRect] = []
    for nextChild in Utils.get_children_of_type(wrapper, TextureRect):
        if nextChild is TextureRect: texRects.append(nextChild)
    if texRects.size() < thisContainer.photos.keys().size():
        for nextTexIndex: int in range(texRects.size(), thisContainer.photos.keys().size()+1):
            var newTexRect: TextureRect = TextureRect.new()
            wrapper.add_child(newTexRect)
            texRects.append(newTexRect)
    elif texRects.size() > thisContainer.photos.keys().size():
        for nextTexIndex: int in range(thisContainer.photos.keys().size()-1, texRects.size()):
            wrapper.remove_child(texRects[nextTexIndex])
            texRects[nextTexIndex].queue_free()
    var i: int = 0
    for nextPhotoKey: String in thisContainer.photos.keys():
        texRects[i].texture = SaveManager.loadedPhotos[nextPhotoKey]
        i += 1
