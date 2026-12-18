class_name OverlayMenu
extends CanvasLayer

@export var filmCameraOverlay: FilmCameraOverlay
@export var actionMenuOverlay: ActionMenuOverlay

func show_overlay(_type: Const.OverlayType) -> void:
    match _type:
        Const.OverlayType.FILM_CAMERA:
            filmCameraOverlay.show()
        Const.OverlayType.ACTION_WHEEL:
            filmCameraOverlay.hide()
            actionMenuOverlay.show()
