# SLASH2 Configuration (`slcfg`) Parser

This document describes the implementation of the slcfg SLASH2
deployment configuration file parser and in-memory structure.

## Overview

The lexer and parser are contained in `slash2/share/lconf.l` and
`share2/share/yconf.y` respectively, and all other configuration related
code is contained in `slash2/share/cfg_common.c` with per-component
specific code in
`slash2/{mount_slash,sliod,slashd}/ctl_{cli,iod,mds}.c`.

We use a standard yacc-style parser that processes a slcfg file.
A symbol table is maintained in `yconf.y` that lists recognized symbol
names for key/value fields that pertain to each slcfg global/local
setting, site, and resource.

The configuration settings are stored in one global variable:
`globalConfig`.
Global and local settings are stored directly in members in this
structure.
Sites are stored in `globalConfig.gconf_sites` and resources specified
under each site are stored in `site_resources` of the respective site.
Cluster type resources may have multiple "resource members" which are
simply pointers to their full resource profile.
Otherwise, resources have just one member which is represents the actual
resource.
Finally, members may have one or more NIDs (network IDs e.g. IP
addresses for TCP/IP peers) that can be used to contact the resource.

Resources are stored in a hash table for fast lookup access.

## Networking

Specification of LNET routes and routers can be directly listed in
slcfg.
These strings are parsed and specified in the appropriate LNET variables
such as `LNET_NETWORKS`, `LNET_ROUTES`, `LNET_IP2NETS`, for example.

## API

There are APIs for easy iteration over various slcfg structures.
`SL_MDS_WALK()` runs a piece of code against every MDS.
`CONF_FOREACH_*()` is a macro that expands to iterating over various
structures such as sites, resources, and resource members.

Most other slcfg related APIs are listed in `slash2/include/slconfig.h`.

## Initialization

The slcfg parsing engine is started by `slcfg_parse()`.
This routine:

* examines local network interfaces on the system
* opens and lexes and parses the contents of the slcfg file specified
* performs sanity checks on the settings listed in the slcfg
* scans through the configuration and resolves symbolic references
* ends processing if any errors are encountered

The next initialization stage occurs via `libsl_init()`.
This routine:

* initializes various LNET/PSCRPC settings such as TCP ports, routes,
  networks, etc.
* scanning/caching of local NIDs the host is configured to have
* determination of which profile from slcfg this instance pertains to
