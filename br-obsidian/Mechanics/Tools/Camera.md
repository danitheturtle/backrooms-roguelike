The mechanical eye can see what [[The Creator]] tries to hide from our brains. Its illusions are ineffective against machines, making cameras our ultimate weapon.

* Player starts with a film camera
* **the film camera is the only way of exfiltrating images from the backrooms**
* Some things ([[Null Zone]]s, [[Alternate Wavelength]] Puzzles) can only be seen through a mirror, like the one in an SLR camera, or in a photo. alternate wavelength objects are worth points to photograph
* After getting a digital camera upgrade, player can use the camera's digital viewfinder held up in front of them to visualize camera-only things in real time
* Taking a photo with a digital camera attracts the ravenous hunger of The Creator. The photo never makes it off the device as the second its stored to memory a black blobby entity comes out of the walls and eats the data and destroys the camera, requiring the player to get a new one
* Object must be in focus to count for points
* Some [[Alternate Wavelength]] puzzles and [[Wall Writing]] are only visible through a camera
* all cameras can zoom

technical:
- child camera with fixed aspect ratio that can be rendered on a subviewport while in the mode. we'll be rendering surrounding UI like f-stop and exposure levels like you'd see through a normal viewfinder
- always use parent camera's transform. Child camera object is more about controlling the photo and mechanics of a camera, not its position.
- look behavior functions identically at slower speed. speed slows down the more zoomed in you are
- panning pans in the camera's local plane by adjusting the length of a spring arm up to a max length. Hopefully this solves for panning into walls
- when exiting mode, tween position back to origin while maintaining orientation before transitioning back to 