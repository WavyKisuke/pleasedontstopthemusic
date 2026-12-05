TARGET = iphone:clang:latest:14.0

include $(THEOS)/makefiles/common.mk

# Build this as a standalone library, matching the known-good jailed workflow.
# library.mk merges the arm64 and arm64e slices and performs Theos/ldid signing.
LIBRARY_NAME = PleaseDontStopTheMusic

# LiveContainer loads the 64-bit iOS app slice.
PleaseDontStopTheMusic_ARCHS = arm64

PleaseDontStopTheMusic_FILES = Tweak.x
PleaseDontStopTheMusic_CFLAGS = -fobjc-arc
PleaseDontStopTheMusic_FRAMEWORKS = Foundation CoreFoundation AVFoundation
PleaseDontStopTheMusic_LDFLAGS = -Wl,-segalign,4000

include $(THEOS_MAKE_PATH)/library.mk
