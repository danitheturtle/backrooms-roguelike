& = targeting next update

- 2 - limit number of ropes that can be tied to a given anchor
- 2 - upwards velocity above pivot is uncapped and player can wiggle themselves into a situation where they launch up very high
- 2 - activate vault immediately after jumping. jump only lands if vault isn't detected. requiring an extra jump input is unecessarily complex
- 2 - if you jump off a rope you shouldn't be able to jump off the same rope / ladder until you hit the floor
- 3 - vault cast has to be centered otherwise you don't move into the space. especially hard on trackpad where moving camera while moving other things is hard
- 3 - Make object placement puzzle code reusable
- 3 - bake connector height from floor
- 3 - some players have an instinct to press squeeze to get into small wall holes directly in front of them, test out activating vault if squeeze doesn't detect squeeze/shimmy space
- 3 - you can dupe rope by spamming jump if the rope is short near a ledge. it has to do with unattaching and re-attaching at a new position rapidly so the rope length changes a lot and overwhelms length checks. the longer the rope is the faster this happens
- 3 - secondary tutorial system for single, obvious key press in center of screen that's unmissable. some players don't read and learn via gameplay but will get stuck without a few prompts like action wheel
- 5 - rope controls are unintuitive. player expects to move upwards immediately and most don't realize you have to climb into the wall to change height
- 5 - Shimmy updates
	- 3 - a ledge that is just barely big enough to stand on prevents jumping
	- 3 - if you are still in squeeze and have space to crouch, you can't (related to issue of having space to unsqueeze but still staying in squeeze state)
- 8 - fix connections
	- 5 - combine connectionpair with adjacency detection for consistent hole punching
	- 5 - incorporate UV offset into hole punching
	- 5 -parent/child relationship for connection pairs so only one of them generates inner edges, molding, and door. the parent is the one with higher specificity coming out of levelgen (locked, blocked). if there's a tie, its the last one added
- 5 - add a greybox exit room
- 5 - add a greybox start room
- 8 - film photography player behavior that understands whats being photographed
- 8 - Photo scoring system with tagging and multipliers
- 5 - can get stuck under a bunch of props that are frozen (chair pit)
- 8 - ramp ambient light power depending on distance inside room boundary. Each room gets its own bespoke level calculated based on number of lights turned on.
	- This lets us raise base light level while letting some areas be extra dark and some extra bright. Default should be midrange
* 5 - Material palettes.
	* Each biome has a set of material slots (wall1, wall2, floor, ceiling, etc.) and a material palette tells those slots which material to use. One palette per room
	* how do drop ceiling lights work? may need to exclude them 
	* rooms get a palette whitelist and blacklist
- 3 - flashlight texture projection with 2 hard circles, one to simulate bounce light? hopefully it won't look shit
- 5 - tutorial text needs to be bigger and scale with screen resolution. make UI Scale setting actually do something
- 3 - (might be wrong) store ropePivotDir when player gets close and use it until the player backs away again. this will let us climb against the rope anchor even when player is directly below
- 5 - behavior to peer around corners like dishonored
- 2 - dragging an object with ropes anchored to it automatically picks up the ropes
- 5 - dragged object rotation (remove axis lock)
- 13 - Movement Rework
	- 8 - nothing should be instantaneous
	- 8 - add position tweening, and don't make it linear or ease_in_out. currently the lack of animation between states plus lack of inertia makes the game feel like a prototype
	- 3 - jump is too jarring. it starts too fast - too cartoonishly springy (related to movement update)
- 8 - loading screen, especially important for slower PCs and mobile
- 8 - add bhopping and adjust how sprint/jump speeds work https://adrianb.io/2015/02/14/bunnyhop.html
- 13 - Alternate methods of input
	- 5 - detect trackpad and trackpad type. share gesture based scrolling with touch screen. Both two finger scroll and a zoom should work for object movement.
		- mac trackpad works differently. click and drag doesn't report in the same way unless you hard press. three finger touch also works for touch drag. but a soft press doesn't
	- 5 - Controller
	- 8 - Touch
* 8 - tutorial log from pause menu that shows you all tutorials you've seen
- 8 - indicator on screen for available actions and current player state
- 5 - When squeezing, constrain player camera 160 degrees along the axis of squeezing. For gaps where both sides are geometry, rotate towards player camera normal
- 13 - sound systems, including music,sfx and spacial audio
	- audibly call out when new tutorial appears on screen
- 13 - navmesh + runtime generation for connections
- 13 - Sub-generation
- 13 - localization
- 5 - save slot rename, sort by save time
- 13 - final ui
#### Levelgen
- levelgen needs to only pick 2 or 3 connectors per room and discard the rest until generating loopbacks. There are too many connections off of every room and it leads to shorter overall paths as the generator quickly fills the space
- one-way pitfalls generate all the time
- dead ends generate all the time
- levelgen needs to always have a player spawn object for killfloor to work
- should prioritize generating near the room the player is in
