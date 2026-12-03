& = targeting next update

- fix connections
	- 5 -&- combine connectionpair with adjacency detection for consistent hole punching
	- 1 -&- remove UV offset wherever it exists on connections. it breaks hole punching
	- 5 - incorporate UV offset into hole punching
	- 5 -&-parent/child relationship for connection pairs so only one of them generates inner edges, molding, and door. the parent is the one with higher specificity coming out of levelgen (locked, blocked). if there's a tie, its the last one added
- 5 -&- collision performance problems
- 5 -&- add a greybox exit room
- 5 -&- add a greybox start room
- 8 - film photography player behavior that understands whats being photographed
- 8 - Photo scoring system with tagging and multipliers
- 8 - ramp ambient light power depending on distance inside room boundary. Each room gets its own bespoke level calculated based on number of lights turned on.
	- This lets us raise base light level while letting some areas be extra dark and some extra bright. Default should be midrange
* 5 - Material palettes.
	* Each biome has a set of material slots (wall1, wall2, floor, ceiling, etc.) and a material palette tells those slots which material to use. One palette per room
	* how do drop ceiling lights work? may need to exclude them 
	* rooms get a palette whitelist and blacklist
- 3 - flashlight texture projection with 2 hard circles, one to simulate bounce light? hopefully it won't look shit
- 2 - dragging an object with ropes anchored to it automatically picks up the ropes
- 5 - dragged object rotation (remove axis lock)
- 8 - add position tweening, and don't make it linear or ease_in_out. currently the lack of animation between states plus lack of inertia makes the game feel like a prototype
- 8 - loading screen, especially important for slower PCs and mobile
- 8 - add bhopping and adjust how sprint/jump speeds work https://adrianb.io/2015/02/14/bunnyhop.html
* 8 - tutorial log from pause menu that shows you all tutorials you've seen
- 13 - sound systems, including music,sfx and spacial audio
- 13 - navmesh + runtime generation for connections
- 13 - Sub-generation
- 13 - localization
- 5 - save slot rename, sort by save time
- 13 - final ui

Squeeze / Shimmy updates:
- 2 - let player jump on ledges
- 1 - a second squeeze input will unsqueeze even if still on ledge when there's room, causing the player to fall. running and jumping should also exit the shimmy state
- 1 - players can enter and exit shimmy differently than they exit squeeze; figure out how to decouple the systems
- 5 - When squeezing, constrain player camera 160 degrees along the axis of squeezing. For gaps where both sides are geometry, rotate towards player camera normal
- 3 - unsqueeze the player once ledge detection finds a floor to stand on in the last point check

Object Placement puzzles:
- 1 -&- snap held prop into puzzle solution while still grabbing it if its close and within 30 deg
- 1 -&- freeze a solved object placement puzzle. make puzzle piece non-interactable
- 3 -&- Tell the player they almost have the solution and hint about orientation if they place the tutorial object placement prop in the right spot but wrong orientation'
- 3 -&- Make the code reusable

Tutorial Layout Updates:
- 5 -&- add rope climb, pickup, attach, descend section to final part of tutorial
