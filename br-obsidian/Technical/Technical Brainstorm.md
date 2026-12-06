"How do you make sure a game is technically ready for release"
https://www.reddit.com/r/godot/comments/1ximjxu/comment/19ru431l9afs3/


ropes:


invisible line below pivot that acts like a wall even if none exists for the purpose of the algorithm (maybe working)
* if no collision, move normally until directly below pivot. treat directly below pivot like invisible wall for climbing logic

walking into a wall while attached to rope should start the process of climbing, regardless of whether the player is facing the rope

to start climbing the rope angle has to be small enough (start at 15 deg). if its bigger than that, move in direction of rope instead given player input and collision

(done) if pivot angle is greater than 15, do nothing in the air 

(done) if on floor, by default move normally

(done) if length to pivot is shorter than player height but longer than vault cast length, start vaulting

(done) if length to pivot is less than vault cast length, stop climing and let vault take over

(done) any move dir can cause the rope to extend/contract if its aligned with pivotHorDir or collision normal

(done) calculate rope direction to player on xz plane. then compare to player's basis z vector to get direction moved on the rope
* if colliding with a wall, use collision normal instead of rope direction

(done) if collision normal doesn't line up well with rope direction, do nothing. if angle between pivotXZ and collision normal is more than 90 deg, exit