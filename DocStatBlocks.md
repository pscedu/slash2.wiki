# Disk usage accounting

## Overview

This document describes the implementation of support for the `struct
stat` member `st_blocks` of a file.

This design does not support the `cluster_noshare_lfs` I/O system
resource type.

When CRC updates are sent from the I/O server, `sliod(8)` tacks the
value of the stat(2) member `st_blocks` for the file into the RPC.

When received by the MDS, the MDS takes the following actions:

* the new file size sent by the I/O server is checked if it extends the
  current file size as known to the MDS.
* the index for the IOS sending the update is looked up in the file's
  replication table.
* a delta between the current `ino_repl_nblks[iosidx]` value and the new
  value as sent by `sliod` is calculated and this difference is added to
  the `sst_blocks` value.
* at this time, the `fcmh_sstb` are written via SETATTR into the
  metadata backend file system without journal logging.
* the `ino_repl_nblks[iosidx]` value is updated and the inode/inox is
  written via WRITE into the metadata backend file system without
  journal logging.
* the bmap CRCs are updated to the new values specified in the RPC and a
  journal entry is written containing:
  * these CRC values
  * the new file size
  * whether the file size constituted an extending
  * the IOS replica table index
  * the new `ino_repl_nblks[iosidx]` value
  * the new aggregate `sst_blocks` value.

On replay, these same steps are (essentially) taken to recover any loss.
