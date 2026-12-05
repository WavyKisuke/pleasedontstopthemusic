all::
	$(MAKE) -C rootless package FINALPACKAGE=1
	$(MAKE) -C rootful package FINALPACKAGE=1
	$(MAKE) -C jailed clean
	$(MAKE) -C jailed
	cp jailed/.theos/obj/debug/PleaseDontStopTheMusic.dylib jailed/PleaseDontStopTheMusic.dylib

clean::
	$(MAKE) -C rootless clean
	$(MAKE) -C rootful clean
	$(MAKE) -C jailed clean
