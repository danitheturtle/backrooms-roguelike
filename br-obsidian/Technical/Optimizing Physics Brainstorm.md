Godot is overwhelmed by physics objects currently

every instanced room has tons of collision objects, and even more if its got multiple hole punches.

in the room script, check for dist to player every frame. if its bigger than something like Chunk Size, disable everything until player gets close again
- what happens when levelgen adds a new room connected to a disabled room?
- what gets disabled in the room?
- how do subrooms work?