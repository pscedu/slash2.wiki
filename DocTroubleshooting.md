# Troubleshooting SLASH2 deployment problems

This guide lists a few strategies to perform when administering a SLASH2
deployment when troubleshooting problems to find root causes.

## A problem is discovered

Hopefully a proactive monitoring and automated test system is in place
exercising common system operations the deployment experiences
(simulated or replayed real workloads) and not a user report.
Nonetheless,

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

## Step 2: simple operations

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
