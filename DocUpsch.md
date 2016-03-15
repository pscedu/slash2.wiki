# Update scheduler

## Overview

The update scheduler (upsch) is a scheduling engine that coordinates the
transmission of information and instructions to peers on a SLASH2
network.
Such activity includes garbage reclamation and replication arrangements.

upsch has the following features:

* Resume automatically after a reboot of the metadata server.
* For replication, queueing with limits between available source and
  destination resources.
* Ability to track live replication status.
* Must handle unreliable source and destination nodes during
  communication.
* Update metadata as notifications are received from peers.

## Replication Implementation

Replication requests are issued by the client on a per-bmap,
per-destination basis.
They may be batched for less overhead on processing/user expression but
fundamentally operate at this atomic level.

For example, if a user wishes to replicate the contents of all data in
all files hierarchically below his directory to another IOS, `msctl`
will recursively examine each file and serially issue requests for each
bmap.
Specification of the bmap index number as -1 is short hand notation that
means to apply the operation to all bmaps belonging to the specified
file.

Replication requests received by the MDS are treated like any other
update that the engine must process:

* register a new replica in the file's replica table if the destination
  IOS is not already listed in this table
* load the bmap metadata
* sanity check the requested operation
* update the bmap's replica table to the `QUEUED` state for this IOS
* update the upsch database by adding an entry for this piece of work

Updates (work items) that the engine will process are specifically not
all held in memory simultaneously by design.
Instead, work is divided into two priority groups:

* critical/operational work, which do all stay in memory
* regular work, which stays in the database and is periodically paged in
  when deemed appropriate

### The upsch database

The upsch database is rebuilt upon startup or when corruption is
detected.
The database will be rebuilt from the last backup which is created
periodically during normal operation.
Thus there are windows of time where entries can be lost when created
between backups.
Such occurrences manifest rarely in practice.

Upon total loss of backups the entire file system must be rescanned to
reconstruct the database.

### Work processing

Critical work items are processed immediately by the engine.
These types of work include cleaning up in-memory structures when an IOS
connection goes down or paging in regular priority work.

Certain conditions may trigger the page-in of regular priority work:

* at MDS startup
* when a user request comes into the system (if the system is idle,
  otherwise the new request will be treated like any other)
* when a queue explicitly drains enough to fit another replication
  arrangement for both a source and destination IOS

The page-in operation consults the database looking for any applicable
work to perform.
For each IOS destined for updates, a maximum number of regular work
items may be paged in.

Regular work is divided into classes to prioritize scheduling.
The classes include administrator priority levels and user priority
levels.
Work requests in the same class have the same likelihood of being
selected and are selected randomly across the number of users and groups
in the request queue in accordance with the maximum limits for each IOS
imposed by the engine as described above.
The class levels are so designed to give administration priority, which
takes first precedence, as well as user priority for enqueued activity.

When a piece of work is processed, the IOS is contacted and instructed
as per the given update work unit.
In the case of arranging a replication between a source and destination
IOS, the destination is instructed told where to pull from (i.e. the
source IOS), as the arrangements provided by the MDS are respectful of
any queue lengths and bandwidth reservation policies.

The queue lengths heuristic tracks an estimate of ingress, egress, and
aggregate activity occurring at each IOS.  These estimates are
continually updated by the IOS themselves when RPC traffic is inflight,
and these updates are sent frequently during communication with the MDS.
If the queues reach a certain limit, the MDS considers the IOS too busy
to schedule additional work until the IOS reports free space in a
subsequent update.

Metadata in the MDS is updated so any such operations do not reoccur and
are persistent in case communication is severed and needs to be reissued
once the link becomes available once again.
All replication activity is idempotent since the MDS is the single point
of authority for such data consistency.

When an IOS reports completion (either success or failure), the MDS
updates any metadata; e.g. after a successful replication, the IOS report
of this event to the MDS results in the MDS reading, modifying, and writing
the changes to the bmap metadata for this IOS.
The state in the bmap's replica table for this IOS will be changed from
from `QUEUED` to `VALID` and the database entry representing this work
will be deleted.

## Development tasks

* Dynamic bandwidth reservation policy modification.
  Must have the ability to change the link bandwidth reservations on the
  fly.
