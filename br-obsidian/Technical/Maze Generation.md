The current maze generator uses an adaptation of the ["growing tree"](https://weblog.jamisbuck.org/2011/1/27/maze-generation-growing-tree-algorithm) algorithm. I highly recommend reading the linked blog on this algorithm since it showcases how to configure it in an easy to visualize case. The main difference is that instead of maintaining a list of cells, our algorithm maintains a list of connectors. 

Adapted from the blog:
1. Let C be a list of connectors, initially empty. Add each connector from the initial room to C.
2. Choose a connector from C, and generate a connecting room that does not intersect with any previously generated room, adding each of its connectors to C. If no room fits, remove the connector from C.
3. Repeat #2 until C is empty.

Our control over this algorithm comes from how we "choose a connector from C".
Right now C is partitioned by which chunk each connector's min corner is in. One chunk is generate at a time, which means only one partition of C is sampled from and emptied at a time. This is necessary for performance since we want infinite generation.

Within each partition of C, a connector is sampled at random weighted by each connector's "sample weight", but if you take a look at the blog, this is not the only sampling method available. We can weight samples in different ways by how recently the connector was added to C, randomly force selection of the newest connector or apply some other kind of random bias. The blog's demo can give an idea of what these different selection methods do, but we won't know exactly how it translates into the game until we playtest. 