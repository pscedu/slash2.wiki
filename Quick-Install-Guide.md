## Obtaining the software: ## 

### Notes about the SLASH2 Source ### 
* There are no binary packages for SLASH2.  You must compile from source.
* These quick instructions assume that you are using Linux. FreeBSD has worked for prior versions. Be sure to install gmake and proceed with much patience.
* In the event of IO server reconfiguration, do not remove the source after installation.
* Unless you are a developer of SLASH2, you should use the code https://github.com/pscedu/slash2-stable

### Source Location ###
* It is very important that you make a note as to where you place the source. It will be known as $SRC_DIR within configuration files.
* Create a new directory for the source. The recommended path is ````/usr/local/src/SLASH2/slash2-stable````

### Downloading the source ###

Change to your new source directory:
````cd /usr/local/src/SLASH2````

If you can install git on your server, do a local clone...
````$ git clone https://github.com/pscedu/slash2-stable````

Otherwise click the green "clone or download" button and select the zip download from https://github.com/pscedu/slash2-stable

## Dependencies ##

SLASH2 has been known to build on Ubuntu LTS 16.04 and Red Hat / Centos Enterprise Linux 7. Please submit an issue in the project if you notice any other dependencies in your distribution.

### Known Packages after Enterprise Linux 7 basic server installation ### 
* byacc
* flex
* fuse
* fuse-devel
* fuse-libs
* gcc
* libacl
* libaio
* libaio-devel
* libcrypt
* libcrypt-devel
* ncurses
* ncurses-devel
* openssl
* openssl-devel
* protobuf
* scons 
* scons-devel
* sqlite
* sqlite-devel

### Note about scons and scons-devel: ###
* Centos users will need to add EPEL Testing first.
* RHEL users do not need any other repositories.
* Ubuntu users do not need any other repositories.

## Use Fuse ##

Put fuse into effect.

````ldconfig````

Verify that fuse is being used. You should see a line for "lib-fuse"

````ldconfig -v````

## Planning Your Configuration files: ##

There are 5 configuration files that must be in place before you make the software.

/usr/local/src/SLASH2/slash2-stable/mk/local.mk
/usr/local/src/SLASH2/slash2-stable/slash2/mk/local.mk

Deployment specific
/usr/local/src/SLASH2/slash2-stable/inf/$DEPLOYMENT/Makefile
See https://github.com/pscedu/slash2/wiki/DocBuild#version-tracked-site-settings for information on how to create your Makefile.

/usr/local/src/SLASH2/slash2-stable/inf/$DEPLOYMENT/$DEPLOYMENT.slcfg
/usr/local/src/SLASH2/slash2-stable/inf/$DEPLOYMENT/$DEPLOYMENT.dcfg

Decide what type of SLASH2 installation you need: MDS - Metadata server (only one per deployment needed), IOS - Input/Output Server or storage back end (at least one per locality), and CLI - client (at least one per locality).