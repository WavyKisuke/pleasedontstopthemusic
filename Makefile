all::
	$(MAKE) -C rootless package FINALPACKAGE=1
	$(MAKE) -C rootful package FINALPACKAGE=1
	$(MAKE) -C jailed clean all FINALPACKAGE=1
	cp jailed/.theos/obj/arm64/PleaseDontStopTheMusic.dylib jailed/PleaseDontStopTheMusic.dylib

clean::
	$(MAKE) -C rootless clean
	$(MAKE) -C rootful clean
	$(MAKE) -C jailed clean
