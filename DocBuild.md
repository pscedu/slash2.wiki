# Building SLASH2

## Overview

This document will refer to subdirectories relative to the root of the
SLASH2 top-level source code directory.

Local customization may be necessary to adapt the code base for a
specific machine/deployment environment.
Such global customizations can be added to `mk/local.mk`:

```sh
$ cat mk/local.mk
DEVELPATHS=0			# disable developer knobs
INST_BASE=/usr/local		# defaults to /usr/psc
```

<!-- ` -->

By default, `INST_BASE` defaults to `/usr/psc`, so it may be desirable
to add `/usr/psc/bin` and `/usr/psc/sbin` to `$PATH` and `/usr/psc/man`
to `$MANPATH`, etc.

Next, select which components of the SLASH2 software will be necessary
for the deployment.
By default, all of the MDS, I/O, and client components are built.
If any of these components is not necessary, you can create local
settings to override the build process by specifying only which
components should be built in `slash2/mk/local.mk`.

For example, to disable building of the MDS, specify only `ion` and
`cli` in `local.mk`:

```sh
$ echo "SLASH_MODULES= ion cli" > slash2/mk/local.mk
```

Also, to enable the installer to pick up the SLASH2 configuration file:

```sh
$ echo "SLCFGV=config/$MYSITE.slcfg:/usr/local/my/inst/dir" > slash2/mk/local.mk
```

## Dependencies

Most dependencies require the "development" version of the following
packages.

### All components (MDS, CLI, IOD)

* [GNU make](http://www.gnu.org/software/make)
* [libgcrypt](http://directory.fsf.org/project/libgcrypt/)
* pkg-config
* byacc (Berkeley yacc is known to work)
* lex (GNU flex is known to work)
* ncurses

### MDS-specific

* slashd (the SLASH2 MDS daemon) requires zfs-fuse, which is included in
  the SLASH2 distribution.
 * libaio is needed by zfs-fuse.
 * OpenSSL is needed by zfs-fuse.
 * [scons](http://www.scons.org/) is needed to build zfs-fuse.
* sqlite3

### CLI-specific

* [FUSE](http://fuse.sourceforge.net/) is also packaged within the
  SLASH2 distribution repository and can be built with:

  ```sh
$ cd distrib/fuse
$ ./configure
$ make
$ sudo make install
```

  <!-- ` -->

  If it is not possible to install the FUSE included in the SLASH2
  distribution, the version provided by the system will be adequate.
  It is simply recommended as the one in SLASH2 is the latest and
  reduces chances of incompatibilities/bugs from older versions or
  vendor modifications.
  In this case, specify the location of `fuse.pc` in
  `$PROJ_ROOT/mk/local.mk`:

  ```sh
$ echo 'PKG_CONFIG_PATH=/usr/local/fuse' >> mk/local.mk
```

## Building instructions

Finally, build the SLASH2 software with `gmake`:

```sh
$ make build
$ sudo make install
```

Note: SLASH2 actually requires `gmake` to build, so make sure this
command is specifically used on systems such as BSD that don't default
to GNU make.

If the build finished without errors, congratulations on compiling the
SLASH2 system source code!
All files will install into `/usr/psc`.
Administrators may now proceed with a SLASH2 deployment by consulting
`sladm(7)`.

If errors were encountered, feel free to gripe, providing error details
and operating system information and version, to the [development
mailing list](Contact).

### System reconfiguration

SLASH2 uses a compatibility discovery system similar to `autoconf` and
the `./configure` scripts offered by many common open source software
projects.
This configuration is automatically generated before the first
compilation and regenerated subsequently based on heuristics when
something on the build host has changed.

In the case of missing system packages, or updated system packages, etc.
when it is necessary to re-perform this configuration probe (such as when
`./configure` would need to be rerun), this configuration can be cleared
so that it will be redone by removing the file
`mk/gen-localdefs-${hostname}-pickle.mk`.

## Recompiling/Upgrading

Updating a SLASH2 checkout via Subversion must be executed from the
top-level projects directory to ensure any changes made in common
libraries outside the SLASH2 source root are also fetched:

```sh
$ make up
```

After source modifications have been made, whether manually or after
pulling updates, recompile the suite:

```sh
$ make build
$ sudo make install
```
