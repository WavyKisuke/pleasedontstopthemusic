all::
	$(MAKE) -C rootless package FINALPACKAGE=1
	$(MAKE) -C rootful package FINALPACKAGE=1
	$(MAKE) -C jailed clean all FINALPACKAGE=1
	# Theos/ldid does not produce a valid arm64e signature for this dylib.
	# LiveContainer's iOS guest process needs the ordinary arm64 slice.
	lipo jailed/.theos/obj/PleaseDontStopTheMusic.dylib -thin arm64 -output jailed/PleaseDontStopTheMusic.dylib

clean::
	$(MAKE) -C rootless clean
	$(MAKE) -C rootful clean
	$(MAKE) -C jailed clean
