class_name Main
extends Node3D

@onready var viewport := get_tree().root
@onready var mainMenu: MainMenu = $MainMenu

const LevelRootScene = preload("res://level_root.tscn")

func _ready() -> void:
    SignalBus.game_paused.connect(on_game_paused)
    SignalBus.game_paused.emit()
    MenuManager.init_from_main($MainMenu, $SettingsMenu, $SaveSelectMenu, $PauseMenu, $OverlayMenu, $HUDMenu)
    await create_level_root()
    SignalBus.game_exited.connect(on_game_exited)
    SignalBus.game_unpaused.connect(on_game_unpaused)
    SignalBus.game_created.connect(on_game_created)
    SignalBus.game_loaded.connect(on_game_loaded)
    SignalBus.game_saved.connect(on_game_saved)
    SignalBus.tutorial_started.connect(on_tutorial_started)
    SignalBus.new_run_started.connect(on_new_run_started)
    SaveSlot.load_finished.connect(on_load_finished)
    SaveSlot.save_finished.connect(on_save_finished)
    LevelManager.level_ready.connect(on_level_ready)
    # init state
    State.reinit()
    # debug
    #mainMenu.on_tutorial_pressed.call_deferred()
    #mainMenu.on_new_game_pressed.call_deferred()

func create_level_root() -> void:
    if LevelManager.root != null: LevelManager.root.queue_free()
    LevelManager.root = LevelRootScene.instantiate()
    add_child.call_deferred(LevelManager.root)
    await get_tree().physics_frame

func on_game_paused() -> void:
    get_tree().paused = true

func on_game_unpaused() -> void:
    get_tree().paused = false
    SignalBus.goto_hud_menu.emit()

func on_game_exited() -> void:
    get_tree().quit()

func on_game_created() -> void:
    get_tree().paused = false
    SaveSlot.create_game()
    SignalBus.new_run_started.emit()
    # debug
    #get_tree().paused = true
    #SignalBus.release_mouse.emit()

func on_game_loaded(_saveID: int) -> void:
    get_tree().paused = false
    SaveSlot.load_game(_saveID)

func on_load_finished() -> void:
    State.rng.seed = SaveSlot.save.runs[SaveSlot.save.runs.size()-1].runSeed
    LevelManager.load_game()

func on_game_saved() -> void:
    SaveSlot.save_game()

func on_save_finished() -> void:
    pass

func on_tutorial_started() -> void:
    get_tree().paused = false
    LevelManager.load_tutorial()

func on_new_run_started(_nextSeed: int = -1) -> void:
    # reset random number gen
    if _nextSeed != -1:
        State.rng.seed = _nextSeed
    else:
        State.rng.randomize()
    SaveSlot.start_new_run(State.rng.seed)
    LevelManager.start_new_run()

func on_level_ready() -> void:
    SignalBus.goto_hud_menu.emit()
    SignalBus.goto_overlay_menu.emit(Const.OverlayType.ACTION_WHEEL)
    SignalBus.capture_mouse.emit()
