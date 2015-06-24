# Truncation Handling

## Overview

This document describes the implementation of truncate operations in
SLASH2.

There are two kinds of truncates:

* full truncate i.e. truncate to file offset position zero
* partial truncate i.e. truncate to a non-zero file offset position

### Full truncation

In the MDS, full truncates cause the file generation number to be bumped
and recording of the old file ID (FID) and file generation number
(fid+gen) into a logfile which is eventually shipped to all sliods that
were registered in the file replica table.
Once these logfiles are successfully received by all sliods they pertain
to and the sliods reply signifying the actions have been applied, these
logfiles are deleted.

Other actions that evoke this same garbage collection mechanism are:

* `unlink(2)` syscall
* a clobbering `rename(2)` i.e. overwriting an existing file

### Partial truncation

Partial truncation is caused solely by the `truncate(2)` system call.

First, if the file is already marked `IN_PTRUNC`, signifying that it is
already handling partial truncation resolution (i.e. the steps outlined
here), failure is returned immediately to the client issuing the
`SETATTR` and the client is registered on a list to be notified of
completion after resolution has occurred.
Only one partial truncation on a file can be happening at any given
time.

Next, the file is marked (in memory only, for now) `IN_PTRUNC` and the
client is notified that this behavior is taking place.
At this point, it is the client's responsibility to reissue this
`SETATTR` operation in case of communication failure as the MDS provides
no guarantees yet that the operation will be recorded by a journal or
other persistent behavior tracker.

Next, any leases currently granted to clients for bmaps included within
or falling after the partial truncate file offset position (hereby
referred to as the _ptrunc position_) are instructed
to released.

The MDS then waits for clients to relinquish all said leases, waiting a
maximum of the bmap timeout time in the case of unresponsive clients.

The next action is determined depending on the value of the ptrunc
position:

* if the ptrunc position falls cleanly between two bmaps, the following
  actions are taken:
  * bmaps after the ptrunc position are marked `VALID` &rarr; `GARBAGE`
    and written to disk, and journaled;
  * the new file size is saved in `sst_size` and written to disk without
    journaling; and
  * the `IN_PTRUNC` flag is cleared from the file
* if the ptrunc position falls within a bmap, [Update
  Scheduler](DocUpsch) work is queued to resolve the CRC recalculation
  for the affected sliver that must occur before processing can return
  to normal.

All full bmaps past the ptrunc position are marked `VALID` &rarr;
`GARBAGE` and the bmap where the ptrunc position lies is marked `VALID`
&rarr; `TRUNCPNDG`.

At earliest convenience (although of higher priority than any
replication activity), a randomly selected `TRUNCPNDG` marked `sliod` is
asked to perform the CRC recalculation.
When one finally does, the bmap is marked `TRUNCPNDG` &rarr; `VALID` and
other replicas are marked `TRUNCPNDG` &rarr; `GARBAGE`.

At this point, the MDS issues `BMAP_WAKE` notifications to the original
client as well as to any new clients that attempted `SETATTR` or
`BMAP_LEASE` requests since `IN_PTRUNC` was set.
If a connection to the MDS is ever lost, the clients are themselves
responsible for reestablishing and reissuing requests.

## Development tasks

In either case, after any bmaps have been marked as `GARBAGE`, [Update
Scheduler](DocUpsch) should schedule work to reclaim space for file holes
created for any sliods that support operations such as `fallocate(2)`.
After notifications, the MDS can free any such bmaps.
