class_name OverlayMenu
extends CanvasLayer

@export var debugOverlay: DebugOverlay
@export var filmCameraOverlay: FilmCameraOverlay
@export var actionMenuOverlay: ActionMenuOverlay

func show_overlay(_type: Const.OverlayType) -> void:
    match _type:
        Const.OverlayType.FILM_CAMERA:
            debugOverlay.hide()
            filmCameraOverlay.show()
        Const.OverlayType.ACTION_WHEEL:
            debugOverlay.hide()
            filmCameraOverlay.hide()
            actionMenuOverlay.show()
        Const.OverlayType.DEBUG:
            filmCameraOverlay.hide()
            actionMenuOverlay.hide()
            debugOverlay.show()
