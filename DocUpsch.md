# Update scheduler

## Overview

The update scheduler (upsch) is a scheduling engine that coordinates the
transmission of information and instructions to peers on a SLASH2
network.
Such activity includes garbage reclamation and replication arrangements.

upsch has the following features:
* Resume automatically after a reboot of the metadata server.
* For replication, load balance between available source and destination
  resources.
* Be able to indicate/track live replication status.
* Must handle unreliable source and destination nodes during
  communication.
* Update metadata as notifications are received from peers.

## Implementation

Replication requests are issued by the client on a per-bmap,
per-destination basis.
For example, if a user wishes to replicate the contents of all data in
all files hierarchically below his directory to another IOS, `msctl` will
recursively examine each file and serially issues requests for each
bmap.
Short hand notation of bmapno equal to -1 means that the replication
operation should apply to all bmaps belonging to the specified file.

Replication requests received by the MDS are treated like any other
update that the engine must process:

* register a new replica in the file's replica table if the destination
  IOS is not already listed in this table
* load the bmap metadata, sanity check the pending operation, and update
  the bmap replica table to the QUEUED state for this IOS
* update the upsch database by adding an entry for this piece of work

Updates (work items) that the engine will process are specifically not
all held in memory simultaneously by design.
Instead, work is divided into two priority groups:

* critical/operational work, which do all stay in memory
* regular work, which stays in the database and is periodically paged in

The upsch database is rebuilt upon startup or when corruption is
detected.

Critical work items are processed immediately by the engine.
These types of work include cleaning up in-memory structures when an IOS
connection goes down.

At startup, or when a piece of work comes in (if the system is idle), or
when bandwidth becomes available from the reservation system, a request
to page-in actual work is triggered by the engine.
The page-in operation consults the database looking for any applicable
work to perform.
For each IOS destined for updates, a maximum number of regular work
items may be paged in.

Regular work is divided into classes to prioritize scheduling.
The classes include administrator priority levels and user priority
levels.
Work requests in the same class have the same likelihood of being
selected and are selected randomly in accordance with the maximum limits
for each IOS imposed by the engine as described above.
The class levels are so designed to give administrator priority, which
takes first precedence, as well as user priority for enqueued activity.

When a piece of work is processed, the IOS is contacted and instructed
by the given update item.
In the case of replication arrangement, he is told where to pull from,
as the arrangements provided by the MDS are respectful of any bandwidth
reservation policies.
Metadata in the MDS is updated so any such operations do not reoccur and
remembered in case communication is severed and need to be reissued once
the link becomes available once again.

When an IOS reports completion (either success or failure), the MDS
updates any metadata; e.g. a completed replication marks the bmap
metadata for this IOS in its replica table from QUEUED to VALID (if the
IOS reported success).

## Development tasks

* Update work request administrator priority.
  Not implemented as described above; only user priority is currently
  implemented.
* Dynamic bandwidth reservation policy modification.
  Must have the ability to change the link bandwidth reservations on the
  fly.
* Source-side load balancing.
  Currently, source IOS's are selected at random, disrespectful of any
  bandwidth reservation policies.
* Replication object cleanup.
  Use of `fallocate(2)` needs to be leveraged to reclaim space.
