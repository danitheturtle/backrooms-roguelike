extends Node

var mainMenu: MainMenu
var settingsMenu: SettingsMenu
var saveSelectMenu: SaveSelectMenu
var pauseMenu: PauseMenu
var overlayMenu: OverlayMenu
var hudMenu: HUDMenu

func init_from_main(
    _main: MainMenu,
    _settings: SettingsMenu,
    _saveSelect: SaveSelectMenu,
    _pause: PauseMenu,
    _overlay: OverlayMenu,
    _hud: HUDMenu
):
    mainMenu = _main
    settingsMenu = _settings
    saveSelectMenu = _saveSelect
    pauseMenu = _pause
    overlayMenu = _overlay
    hudMenu = _hud
    SignalBus.goto_previous_menu.connect(on_goto_previous_menu)
    SignalBus.goto_main_menu.connect(on_goto_main_menu)
    SignalBus.goto_settings_menu.connect(on_goto_settings_menu)
    SignalBus.goto_save_select_menu.connect(on_goto_save_select_menu)
    SignalBus.goto_pause_menu.connect(on_goto_pause_menu)
    SignalBus.goto_overlay_menu.connect(on_goto_overlay_menu)
    SignalBus.goto_hud_menu.connect(on_goto_hud_menu)

func on_goto_previous_menu(previousMenuName: Const.MenuType):
    match previousMenuName:
        Const.MenuType.MAIN:
            on_goto_main_menu()
        Const.MenuType.PAUSE:
            on_goto_pause_menu()
        Const.MenuType.SETTINGS:
            on_goto_settings_menu(previousMenuName)
        Const.MenuType.SAVE_SELECT:
            on_goto_save_select_menu(previousMenuName)

func on_goto_main_menu() -> void:
    settingsMenu.process_mode = Node.PROCESS_MODE_DISABLED
    saveSelectMenu.process_mode = Node.PROCESS_MODE_DISABLED
    pauseMenu.process_mode = Node.PROCESS_MODE_DISABLED
    overlayMenu.process_mode = Node.PROCESS_MODE_DISABLED
    hudMenu.process_mode = Node.PROCESS_MODE_DISABLED
    settingsMenu.hide()
    saveSelectMenu.hide()
    pauseMenu.hide()
    overlayMenu.hide()
    hudMenu.hide()
    
    mainMenu.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
    mainMenu.show()

func on_goto_settings_menu(previousMenuName: Const.MenuType) -> void:
    mainMenu.process_mode = Node.PROCESS_MODE_DISABLED
    pauseMenu.process_mode = Node.PROCESS_MODE_DISABLED
    mainMenu.hide()
    pauseMenu.hide()
    
    settingsMenu.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
    settingsMenu.previousMenu = previousMenuName
    settingsMenu.load_settings_into_controls()
    settingsMenu.show()

func on_goto_pause_menu() -> void:
    mainMenu.process_mode = Node.PROCESS_MODE_DISABLED
    settingsMenu.process_mode = Node.PROCESS_MODE_DISABLED
    mainMenu.hide()
    settingsMenu.hide()
    
    pauseMenu.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
    pauseMenu.show()

func on_goto_save_select_menu(_previousMenuName: Const.MenuType) -> void:
    mainMenu.process_mode = Node.PROCESS_MODE_DISABLED
    pauseMenu.process_mode = Node.PROCESS_MODE_DISABLED
    mainMenu.hide()
    pauseMenu.hide()
    
    saveSelectMenu.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
    saveSelectMenu.show()

func on_goto_hud_menu() -> void:
    mainMenu.process_mode = Node.PROCESS_MODE_DISABLED
    settingsMenu.process_mode = Node.PROCESS_MODE_DISABLED
    saveSelectMenu.process_mode = Node.PROCESS_MODE_DISABLED
    pauseMenu.process_mode = Node.PROCESS_MODE_DISABLED
    mainMenu.hide()
    settingsMenu.hide()
    saveSelectMenu.hide()
    pauseMenu.hide()
    
    hudMenu.process_mode = Node.PROCESS_MODE_PAUSABLE
    overlayMenu.process_mode = Node.PROCESS_MODE_PAUSABLE
    hudMenu.show()
    overlayMenu.show()

func on_goto_overlay_menu(_type: Const.OverlayType) -> void:
    overlayMenu.process_mode = Node.PROCESS_MODE_PAUSABLE
    overlayMenu.show_overlay(_type)
