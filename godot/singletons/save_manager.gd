extends Node
## This singleton's lifecycle is controlled by main.gd

signal save_finished
signal load_finished

const oldestCompatibleSaveVersion: Array[int] = [0,0,3]

const savesRootPath = "user://saves"
const statsFileName: String = "stats.tres"
const saveFileName: String = "savegame.tres"

func slot_name(_save: SaveStats) -> String:
    return _save.customName.replace(" ", "_") + "-" + str(_save.sid)
func slot_folder_path(_save: SaveStats) -> String:
    return savesRootPath + "/" + slot_name(_save)
func slot_stats_path(_save: SaveStats) -> String:
    return slot_folder_path(_save) + "/" + statsFileName
func slot_save_path(_save: SaveStats) -> String:
    return slot_folder_path(_save) + "/" + saveFileName
func slot_run_path(_save: SaveStats, _runIndex: int) -> String:
    return slot_folder_path(_save) + "/run-" + str(_runIndex)
func slot_raw_photo_path(_save: SaveStats) -> String:
    return slot_folder_path(_save) + "/raw"
func slot_next_photo_path(_save: SaveStats, _photoID: int) -> String:
    return slot_raw_photo_path(_save) + "/" + str(_photoID)

var inMemoryMode: bool
var savesOnDisk: Dictionary[int, SaveStats]
var save: Save
var loadedPhotos: Dictionary[String, ImageTexture]

func _init() -> void:
    inMemoryMode = false
    reinit()
    if inMemoryMode: return
    # ensure saves folder exists
    if not DirAccess.dir_exists_absolute(savesRootPath):
        var error = DirAccess.make_dir_absolute(savesRootPath)
        if error != OK:
            push_warning("could not create save directory", error)
            inMemoryMode = true
    load_stats_for_saves_on_disk()

func reinit() -> void:
    savesOnDisk = {}
    for nextPhoto in loadedPhotos.values():
        nextPhoto.free()
    loadedPhotos = {}
    if inMemoryMode:
        save = Save.new()

func load_stats_for_saves_on_disk():
    if inMemoryMode: return
    savesOnDisk = {}
    var saveDirectories: PackedStringArray = DirAccess.get_directories_at(savesRootPath)
    for nextSaveDir: String in saveDirectories:
        # get sid from end of dirname; cast to int
        var nextSaveID: int = int(nextSaveDir.split('-',false)[1])
        var saveStatsPath: String = savesRootPath + "/" + nextSaveDir + "/" + statsFileName
        if !ResourceLoader.exists(saveStatsPath, "Resource"): continue
        var nextData: SaveStats = ResourceLoader.load(saveStatsPath, "Resource")
        savesOnDisk.set(nextSaveID, nextData)

func save_game() -> void:
    if inMemoryMode: return
    save.lastSavedTime = Time.get_unix_time_from_system()
    var nextSaveStats := save.get_save_stats()
    savesOnDisk.set(nextSaveStats.sid, nextSaveStats)
    # ensure folder for save slot
    if not DirAccess.dir_exists_absolute(slot_folder_path(nextSaveStats)):
        var error = DirAccess.make_dir_absolute(slot_folder_path(nextSaveStats))
        if error != OK:
            push_warning("could not create save slot directory", error)
            inMemoryMode = true
            return
    # save the stats
    var saveStatsError = ResourceSaver.save(nextSaveStats, slot_stats_path(nextSaveStats))
    if saveStatsError != OK:
        push_warning("could not save game stats with id " + str(nextSaveStats.sid) + ":", saveStatsError)
        inMemoryMode = true
        return
    # then save the full save resource
    var saveError = ResourceSaver.save(save, slot_save_path(nextSaveStats))
    if saveError != OK:
        push_warning("could not save game with id " + str(nextSaveStats.sid) + ":", saveError)
        inMemoryMode = true
        return
    # ensure folder for raw images
    if not DirAccess.dir_exists_absolute(slot_raw_photo_path(nextSaveStats)):
        var error = DirAccess.make_dir_absolute(slot_raw_photo_path(nextSaveStats))
        if error != OK:
            push_warning("could not create raw photo directory", error)
            inMemoryMode = true
            return
    # persist photos that don't yet exist on disk
    for nextPhotoPath: String in loadedPhotos.keys():
        if ResourceLoader.exists(nextPhotoPath): continue
        loadedPhotos[nextPhotoPath].get_image().save_png(nextPhotoPath)
    save_finished.emit()

func create_game() -> void:
    var nextSlotID: int = 1
    if !inMemoryMode:
        nextSlotID = Utils.first_empty_id(savesOnDisk)
    # called because there might be stray save data on disk
    erase_slot(nextSlotID)
    reinit()
    save = Save.new()
    save.sid = nextSlotID
    save.createdTime = Time.get_unix_time_from_system()
    SignalBus.game_saved.emit()

func load_game(_slotID: int) -> void:
    if inMemoryMode: return
    if !ResourceLoader.exists(slot_save_path(savesOnDisk[_slotID]), "Resource"):
        push_warning("could not load save with id " + str(_slotID) + ". Creating new game instead")
        SignalBus.game_created.emit()
    else:
        var loadedSave: Save = ResourceLoader.load(slot_save_path(savesOnDisk[_slotID]), "Resource")
        save = loadedSave
        load_finished.emit()

func create_container_in_save() -> PhotoContainer:
    # create photo container for start of run
    var nextContainer = PhotoContainer.new()
    nextContainer.cid = Utils.first_empty_id(save.containers)
    save.containers.set(nextContainer.cid, nextContainer)
    save.activeContainerID = nextContainer.cid
    return nextContainer

func create_run_in_save(_nextSeed: int) -> Run:
    var nextRun: Run = Run.new()
    nextRun.runSeed = _nextSeed
    save.runs.append(nextRun)
    return nextRun

# delete tutorial folder and all contents, then re-create defaults
func restart_tutorial() -> void:
    pass

func add_photo(_photo: Image, _meta: PhotoMetadata) -> void:
    var currentSaveStats: SaveStats = savesOnDisk.get(save.sid)
    var photoPath: String = slot_next_photo_path(currentSaveStats, _meta.pid) + ".png"
    var currentContainer: PhotoContainer = save.currentContainer
    currentContainer.photosLeft -= 1
    currentContainer.photos.set(photoPath, _meta)
    loadedPhotos.set(photoPath, ImageTexture.create_from_image(_photo))

func load_container_to_memory(_containerID: int) -> void:
    var containerToLoad = save.containers[_containerID]
    for nextPhotoPath: String in containerToLoad.photos.keys():
        if loadedPhotos.has(nextPhotoPath): continue
        var newImageTexture := ImageTexture.create_from_image(Image.load_from_file(nextPhotoPath))
        loadedPhotos.set(nextPhotoPath, newImageTexture)

func erase_slot(_slotID: int) -> void:
    if inMemoryMode: return
    var slotAbsolutePath: String
    if !savesOnDisk.has(_slotID):
        slotAbsolutePath = savesRootPath + "/slot-" + str(_slotID)
    else:
        slotAbsolutePath = slot_folder_path(savesOnDisk[_slotID])
    if DirAccess.dir_exists_absolute(slotAbsolutePath):
        var deleteResult = Utils.remove_dir_recursive(slotAbsolutePath)
        if deleteResult != OK:
            push_warning("could not clear save slot", deleteResult)
            inMemoryMode = true
