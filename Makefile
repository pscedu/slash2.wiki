all:
	rm -f DocInternals.md
	{								\
		echo "# Internals Documentation";			\
		echo;							\
		for i in Doc*; do					\
			printf '* [';					\
			head -n 1 $$i | sed 's/# //' |			\
			    tr -dc 'A-Z0-9a-z ';			\
			echo "]($${i%.md})";				\
		done							\
	}> DocInternals.md
