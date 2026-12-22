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
func slot_save_stats_path(_save: SaveStats) -> String:
    return slot_folder_path(_save) + "/" + statsFileName
func slot_save_path(_save: SaveStats) -> String:
    return slot_folder_path(_save) + "/" + saveFileName

var inMemoryMode: bool
var savesOnDisk: Dictionary[int, SaveStats]
var save: Save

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

func first_empty_slot_id() -> int:
    if inMemoryMode: return 1
    var emptySlotID = 1
    if SaveSlot.savesOnDisk.size() < emptySlotID: return emptySlotID
    while SaveSlot.savesOnDisk.has(emptySlotID):
        emptySlotID += 1
    return emptySlotID

func save_game() -> void:
    if inMemoryMode: return
    save.lastSavedTime = Time.get_unix_time_from_system()
    var nextSaveStats := save.get_save_stats()
    savesOnDisk.set(nextSaveStats.sid, nextSaveStats)
    if not DirAccess.dir_exists_absolute(slot_folder_path(nextSaveStats)):
        var error = DirAccess.make_dir_absolute(slot_folder_path(nextSaveStats))
        if error != OK:
            push_warning("could not create save slot directory", error)
            inMemoryMode = true
            return
    var saveError = ResourceSaver.save(nextSaveStats, slot_save_stats_path(nextSaveStats))
    if saveError != OK:
        push_warning("could not save game stats with id " + str(nextSaveStats.sid) + ":", saveError)
        inMemoryMode = true
        return
    saveError = ResourceSaver.save(save, slot_save_path(nextSaveStats))
    if saveError != OK:
        push_warning("could not save game with id " + str(nextSaveStats.sid) + ":", saveError)
        inMemoryMode = true
        return
    save_finished.emit()

func create_game() -> void:
    var nextSlotID: int = first_empty_slot_id()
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

func start_new_run(_nextSeed: int = -1) -> Run:
    var nextRun: Run = Run.new()
    nextRun.runSeed = _nextSeed
    save.runs.append(nextRun)
    save_game()
    return nextRun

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
