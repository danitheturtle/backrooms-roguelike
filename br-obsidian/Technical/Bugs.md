* material offset on connectors causes hole punching to break
* uv seam on bottom of wooden chair
* generated connection collision geometry always inherits the parent shape's collision layer even when it shouldn't
* jumping repeatedly lets you climb rapidly. unsure if this is an issue
* a carried ladder's supports are not included in collision exception with climbed ladder, leading to held <-> climbed interaction still existing
* object can be put on wrong collision layer if can_target is true but can_grab is false (only mark as fixed after a playtest without seeing it happen)
* player can use action wheel while performing actions
* rope unwrap check collides with object rope is anchored to