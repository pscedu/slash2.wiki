== Is SLASH2 for us? ==

SLASH2 is a wide area file system. While not exclusive to research, SLASH2 useful to connecting collaborators across town as well as crossing state lines.

If you have ...
* two or more sites that have a trust relationship
* some established form of network connectivity, regional fiber or internet 
* Linux based command line clients that demand local performance of remote files
* the resources to provision at least one storage server (ION) and at least one client (CLI) per site in addition to at least one global metadata server (MDS). Bare metal servers and virtual systems are known to work!

... Then you have the makings of a good use-case.

== Provisioning ==

=== Networking Considerations ===

* All CLI must be able to reach their assigned MDS.
* All ION must be able to reach their assigned MDS.
* The MDS must have a static host name or IP address for all ION.
* A specific port shall be declared in the MDS key file and used by all ION and CLI. Any and all firewalls must open this port for the MDS communication to and from ION/CLI.
* Each ION shall declare in the daemon configuration its own network interface type.
* CLI must have at least one ION within the same LAN/VLAN. Each CLI should be configured to communicate with the closest ION.

=== System Considerations ===

* All CLI/ION/MDS should be a modern Linux distribution. The distribution version and type may be heterogeneous.
* ION shall be installed with a native file system which supports large storage. ZFS, GPFS, Lustre, Gluster, or XFS are fine to use. While more storage is always better, modest sites can start with a few terabytes allocated to storage.
* ION may be heterogeneous in amount of storage and type of native filesystem.
* The MDS and IONs should be bare metal with a 10gigE network card. Although, virtual machines have been known to work.
* CLI can be an application server, a workstation, or a virtual machine.  

