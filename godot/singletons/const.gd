extends Node

# global constants
const MARGIN: float = 0.01
const VOXEL: float = 0.5
const HALF_VOXEL: float = VOXEL / 2.0
const QUARTER_VOXEL: float = VOXEL / 4.0
const CHUNK_VOXEL_SIDE_LEN: int = 128
const CHUNK_WORLD_SIDE_LEN: float = CHUNK_VOXEL_SIDE_LEN * VOXEL
const LEDGE_WIDTH: float = 0.15
const AMBIENT_MAX: float = 0.4
const DISABLE_AROUND_PLAYER_RADIUS: float = Const.CHUNK_WORLD_SIDE_LEN * 0.5

# constant project settings (treat as const at runtime)
var GAME_VERSION = ProjectSettings.get_setting("application/config/version")
var GRAVITY = ProjectSettings.get_setting("physics/3d/default_gravity")
var GRAVITY_VECTOR = ProjectSettings.get_setting("physics/3d/default_gravity_vector")

# global enums
enum OperatingSystem { WINDOWS, LINUX, MAC, IOS, ANDROID }
enum SupportedPlatform { ITCH, STEAM, GOOGLE_PLAY, F_DROID, APP_STORE, NATIVE }
enum BiomeType { LEVEL_0 }
enum ScoreEventType {PHOTO, PUZZLE, EXIT, ONE_WAY}
enum ConnectorType {
    SIMPLE = 0, # Clean cut between matched connectors
    ALT_MOVEMENT = 1, # Cut modified to require alternate movement mode
    NULL_ZONE = 2, # place invisible wall. shouldn't be on critical path
    DOOR = 3, # place a door. min size 2x2 voxels
    ONE_WAY_NULL_ZONE = 4 # same as above but player can only traverse one way
}
enum ConnectorSubType {
    # SIMPLE types. Won't generate if there isn't room
    EMPTY, ARCH, DIVIDED, NARROW,
    # Force alternate movement at this connection
    ONLY_CROUCH, ONLY_CRAWL, ONLY_SQUEEZE,
    # different doors. mostly down to visual and molding difference
    DOOR_WOODEN_01, DOOR_WOODEN_02,
    # Null zone visual distinctions
    NULL_INVISIBLE, NULL_OUTLINED, NULL_LIGHTING_ERROR, NULL_PIXEL_GAP, NULL_SHIMMER
}
enum GameplayPropType {
    OBJECT_PLACEMENT_PUZZLE,
    ALT_WAVELENGTH_PUZZLE,
    LADDER,
    LADDER_FREESTANDING,
    LADDER_TALL,
    FILM_CANISTER,
    ROPE,
    BLUE_ALMOND_WATER,
    WHITE_ALMOND_WATER,
    RED_ALMOND_WATER
}
enum CardinalDirection {
    ZNEG = 0,
    XPOS = 1,
    ZPOS = 2,
    XNEG = 3,
    YNEG = 4,
    YPOS = 5,
}
const CardinalVector: Dictionary[CardinalDirection, Vector3] = {
    CardinalDirection.ZNEG: Vector3.FORWARD,
    CardinalDirection.XPOS: Vector3.RIGHT,
    CardinalDirection.ZPOS: Vector3.BACK,
    CardinalDirection.XNEG: Vector3.LEFT,
    CardinalDirection.YNEG: Vector3.DOWN,
    CardinalDirection.YPOS: Vector3.UP
}

# UI enums
enum MenuType { MAIN, SETTINGS, SAVE_SELECT, PAUSE, OVERLAY, HUD }
enum OverlayType { DEBUG, FILM_CAMERA, ACTION_WHEEL }
enum PopupType { INFO, WARNING, ERROR }
enum InputType { STEAM, MOUSE_AND_KEYBOARD, JOYPAD, TOUCH }

# Color consts
const COLOR_OUTLINE_TARGETABLE = Color(0.216, 0.349, 0.431, 1.0)
const COLOR_OUTLINE_ANCHORABLE = Color(0.789, 0.557, 0.235, 1.0)

# Yellow Light Color OKHSL value ranges
const YellowLight = {
    HUE_LOWER = 0.2889,
    HUE_UPPER = 0.3083,
    SATURATION_LOWER = 0.64,
    SATURATION_UPPER = 0.93,
    LIGHTNESS_LOWER = 0.74,
    LIGHTNESS_UPPER = 0.96,
}
# const colors cannot be defined via OKHSL
const YELLOW_LIGHT_DEFAULT = Color(0.945, 0.938, 0.49, 1.0)
const YELLOW_LIGHT_DEFAULT_BOUNCE = Color(0.966, 0.929, 0.516, 1.0)
