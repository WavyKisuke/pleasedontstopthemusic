TARGET = iphone:clang:latest:14.0

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = PleaseDontStopTheMusic

# LiveContainer guests are arm64 processes. Keep this build thin and avoid
# shipping an arm64e slice with fixups/signing metadata the guest signer must
# reinterpret.
PleaseDontStopTheMusic_ARCHS = arm64

PleaseDontStopTheMusic_FILES = ../Tweak.x
PleaseDontStopTheMusic_CFLAGS = -fobjc-arc
PleaseDontStopTheMusic_FRAMEWORKS = AVFoundation
PleaseDontStopTheMusic_LDFLAGS = -Wl,-segalign,4000

# LiveContainer re-signs imported tweaks with its own app certificate.
# Do not embed a Theos/ldid signature in this artifact.
TARGET_CODESIGN = /usr/bin/true

include $(THEOS_MAKE_PATH)/tweak.mk
