TARGET = iphone:clang:latest:14.0
ARCHS = arm64

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = PleaseDontStopTheMusic

# Use the original author's Logos implementation. LiveContainer ships
# CydiaSubstrate through its TweakLoader, so this must be a tweak, not a
# standalone library with hand-written method_setImplementation hooks.
PleaseDontStopTheMusic_FILES = ../Tweak.x
PleaseDontStopTheMusic_CFLAGS = -fobjc-arc
PleaseDontStopTheMusic_FRAMEWORKS = AVFoundation
PleaseDontStopTheMusic_LDFLAGS = -Wl,-segalign,4000

include $(THEOS_MAKE_PATH)/tweak.mk
