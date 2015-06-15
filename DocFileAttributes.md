# File Attribute Handling

## Overview

Currently SLASH2 has two ways of updating attributes:

* the client can issue a setattr RPC to MDS.
* the I/O server can issue a CRC-update RPC, piggybacking size and
  mtime.

To avoid these two RPCs cross path with each other, we have a utimegen
mechanism so that an attribute update is only allowed by the CRC-update
path if it has the right generation number (utimegen).
This generation number is stored in the ZFS layer (`zp_s2utimgen`) and
is bumped each time we update mtime.
It only applies to mtime.

Using generation number means that the CRC-update path has to compete to
get the right to update the attributes.
Instead, we should really update attributes based on when the
corresponding operation (`chmod(2)`, `write(2)`, etc.) happened on the
client.
Because utimegen only applies to mtime, CRC-update path always increases
file size, which could be a problem as well.
Imagine that a client writes some data to increase the file size and
then decides to truncate the file size.
The final file size could be incorrect.

Another issue with the current mechanism is that the most recent
attributes of a file can be at either MDS or IOS.
When the fchm (file cache entry) of a client needs to be re-established,
where does it get attributes from?
The most recent attributes might still be en route to MDS from IOS.

We could make the current scheme work by adding tricks here and there.
But to make things robust, we need a simpler way.
We will let client be the only one that can update the attributes.
It should work regardless of network delays and service outage.
