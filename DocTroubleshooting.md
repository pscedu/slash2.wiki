# Troubleshooting SLASH2 deployment problems

This guide lists a few strategies to perform when administering a SLASH2
deployment when troubleshooting problems to find root causes.

## A problem is discovered

Hopefully a proactive monitoring and automated test system is in place
exercising common system operations the deployment experiences
(simulated or replayed real workloads) and not a user report.
Nonetheless, when a problem is discovered the root cause service must
first be identified: client (`mount_slash`), IOS (`sliod`), or MDS
(`slashd`).

If the operation causing duress is from reading or writing file data,
then the problem is likely I/O related as thus in the client and/or IOS.
All other operations (e.g. `chown`, `chmod`, `mv`, etc.) are metadata
operations and likely involved the client and/or MDS.

## Common error messages

### Error message: Transport endpoint not connected

The following message is probably the most common when the system
experiences an internal problem:

	/filesystem: Transport endpoint not connected

This means the SLASH2 client software `mount_slash` crashed and
terminated execution.
The file system operation that was expecting a reply, which instead
caused the crash, now receives early end-of-file and the kernel
descriptor to `mount_slash` is closed.

This is a generic error message that will be returned for any
`mount_slash` crash and a bug report should be filed to the development
team.

### Error message: Numerical result out of range

More common for I/O operations (such as `read(2)` or `write(2)`), this
error message may occur for any operation and is the result of
`mount_slash` sending back an invalid return/error code for an
operation.

The kernel does not think the value returned makes any sense for
whichever operation is being handled so it returns this generic error
message.
This is a SLASH2 `mount_slash` bug and a report should be filed to the
development team.

### Generic hang

Symptom: during some operations, such as directory listing or simple
I/O, the process hangs.

## Step 1: basic checks of `mount_slash`

First, check the health of the `mount_slash` service on the problem
host:

	client$ msctl -s conn

If the command hangs, follow the [restart instructions](DocAdmin).

Otherwise examine the `flags` field and look for the 'O' (online) flag for the
MDS connection:

```
client$ msctl -sc
resource                                    host type      flags stvrs txcr #ref
================================================================================
PSCARCH
  archmds                            illusion-mds mds      -O--- 19226    8    0
  sense0s0                          sense0-sliod0 serial   -----     0    0    0
  sense0s1                          sense0-sliod1 serial   -----     0    0    0
```

<!-- ` -->

## Step 2: test simple file system operations

> Note: it may be helpful to run these operations in the background so
> your shell remains interactive in the case that the operations hang.

To narrow the scope to a metadata or I/O issue, perform simple
operations of each type:

	client$ df -h /filesystem

If this command returns immediately without an error, the MDS connection
may be fine.
If it hangs, try another client.
If no metadata operation returns successfully, move the investigation to
the MDS (see below).

Also perform a simple I/O test:

	client$ dmesg > /filesystem/tmp/dmesg.test
	client$ dmesg | diff - /filesystem/tmp/dmesg.test

Again, if succesful, the specific I/O servers involved may be fine.
If there is a hang, move the investigation to the host in question.

A common technique for isolating one misbehaving `sliod` is to arrange
to have basic file contents on each IOS and try to access them all
periodically or when trouble arises:

	client# for ios in ios0@SITE ios1@SITE ios2@SITE; do   \
		    msctl -p sys.pref_ios=$ios;                \
		    echo $ios > /filesystem/tmp/iotests/$ios;  \
		done
	client# cat /filesystem/tmp/iotests/*

If one hangs, the investigation can be narrowed to the specific
`sliod`(s).

The next section provides steps for specific cases based on the errant
operation.
To uncover which operation is causing trouble, if unknown, a system
tracing utility such as `strace(1)` may be used.

### Write I/O operations aren't working

If the errant operation is a `write(2)`, determine the target IOS (I/O
system, i.e. which sense server the write was intended for):

	client$ stat $filename
	  File: ‘$filename’
	  Size: 442             Blocks: 8          IO Block: 32768  regular file
	Device: 26h/38d Inode: 2231507     Links: 1
	Access: (0664/-rw-rw-r--)  Uid: (18475/yanovich)   Gid: (18475/yanovich)
	Access: 2015-05-07 02:03:26.577036088 -0400
	Modify: 2015-05-06 11:34:10.200510939 -0400
	Change: 2015-05-06 11:34:10.200510939 -0400
	 Birth: -

Convert the FID into hexadecimal notation:

	client$ printf "%x\n" 2231507
	220cd3

Now determine which IOS is being used:

	client$ msctl -sb | grep 220cd3
	fid              bmapno flags      refs                ios   seqno
	==================================================================
	0000000000220cd3      0 -W-------     1   sense1s4@PSCARCH       0

Now check that this IOS is healthy:

	mds$ slmctl -sc | grep sense1s4

and:

	sense1# zpool status sense1_pool4

### Read I/O operations aren't working

Check where the data is resident:

	client$ msctl repl-status $file

> ### Hanging client
>
> If `msctl` hangs or gives incorrect output or an error, consider using
> `dumpfid` on an MDFS mirror node to uncover the residency information.
>
> Now analyze the output to map the IOS containing the file's residency.
> Each indicator symbol represents a "bmap" or 128MB region of the file.
> So, a 1GiB file will have eight residency indicators.
> See `msctl(8)` for more details.
>
>	flashback$ dumpfid -o bmaps -o repls /arc_s2ssd/users/foo/myfile
>
> If everything looks OK, resort to actually checking the data on
> backend file systems of the sense servers themselves.
> To do this, identify the SLASH2 file ID ("FID") of the file in
> question:
>
> ```
> client$ stat $file
>   File: '$file'
>   Size: 12288           Blocks: 24         IO Block: 4096   directory
> Device: 804h/2052d      Inode: 32769383     Links: 101
> Access: (0755/drwxr-xr-x)  Uid: (18475/yanovich)   Gid: (18475/yanovich)
> Access: 2013-05-23 15:41:35.875601823 -0400
> Modify: 2013-07-23 17:55:15.850561970 -0400
> Change: 2013-07-23 17:55:15.850561970 -0400
>  Birth: -
> ```
>
> This is used by SLASH2 to access the objects in the backing store.
> Now try to read from the actual backing object on the sense server
> where the data is expected to reside:
>
> ```sh
> pool=4                             # garnered from 'msctl -r' or 'dumpfid'
> inum=32769383                      # taken from stat(1)
> fid=$(printf "%016lx" $inum)       # convert to hex notation
> subdir=${fid:9:1}/${fid:10:1}/${fid:11:1}/${fid:12:1}
>
> sense-ios# sft -cKZ -b $((1024 * 1024 * 128)) \
>              /arc_sliod/$pool/.slmd/*/fidns/$subdir/$fid*
> ```
>
> Alternatively, if the full object path name is already known (e.g.
> from `zpool status -v` output), this path can be directly plugged in
> to the `sft` invocation above.  

Next, check the health of the IOS daemons where the file data bmaps
reside:

	mds$ slmctl -sc

## I/O server hangs

Check if the sliod daemon is alive and not hung:

	ios$ slictl -sc

If this command hangs, then `sliod` is wedged.
Restart it with the following command:

	ios$ pkill -ABRT -x sliod

On some machines where there are multiple instances of `sliod`, you can
discover which instance needs to be restarted with a tool such as
`pstree(1)`.

If the output contains 'O' flags for the MDS and client resources, then
`sliod` is maintaining a basic connection any such services.

If the output does not show 'O' flags for the MDS or any client
resources, then either connectivity is aloof or the client daemon or MDS
daemon is down.

Remember on the sense machines that `slictl` may be used to communicate
with multiple `sliod` instances.
For convenience, the alias commands `slictl0`, `slictl1`, etc. are provided,
each of which defaults to the respective daemon instance.

## MDS hangs

Check if the `slashd` daemon is not hung:

	mds$ slmctl -sc

If responsive, examine the 'O' flags for the client and I/O daemons.

If this command hangs or it has otherwise been determined that the MDS
is hung, kill it in a way to generate a core file:

	mds# pkill -ABRT slashd

The wrapper script (`slashd.sh`) should afterwards automatically restart
a new instance of `slashd`.
