all:
	rm -f DocInternals.md
	{								\
		echo "# Internals Documentation";			\
		echo;							\
		for i in Doc*; do					\
			printf "* [$${i%.md}](";			\
			head -n 1 $$i | sed 's/# //' |			\
			    tr -dc 'A-Z0-9a-z ';			\
			echo ')';					\
		done							\
	}> DocInternals.md
