all:
	{								\
		echo "# Internals Documentation";			\
		echo;							\
		for i in Doc*; do					\
			[ x$$i = xDocAdmin.md ] && continue;		\
			[ x$$i = xDocBuild.md ] && continue;		\
			[ x$$i = xDocConfig.md ] && continue;		\
			[ x$$i = xDocDeploy.md ] && continue;		\
			[ x$$i = xDocInternals.md ] && continue;	\
			[ x$$i = xDocPapers.md ] && continue;		\
			[ x$$i = xDocTroubleshooting.md ] && continue;	\
			printf '* [';					\
			head -n 1 $$i | sed 's/# //' |			\
			    tr -dc 'A-Z0-9a-z ';			\
			echo "]($${i%.md})";				\
		done							\
	} > DocInternals.md
