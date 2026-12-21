export TARGET := iphone:clang:16.5:14.0
export ARCHS := arm64 arm64e
export USE_DEPS := 1
THEOS_PACKAGE_SCHEME ?= rootless

# apps that get restarted after `make install`
INSTALL_TARGET_PROCESSES = Instagram YouTube backboardd

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = LiquidBars

# Hooks/AppBars.x  -> new code: Instagram + YouTube bar support
# Shared/*         -> Liquid Glass renderer taken unchanged from dylv/liquidass
LiquidBars_FILES = Hooks/AppBars.x $(wildcard Shared/*.[xm])
LiquidBars_CFLAGS = -fobjc-arc
LiquidBars_USE_MODULES = 0
LiquidBars_FRAMEWORKS = UIKit QuartzCore CoreText CoreGraphics CoreMotion
ifeq ($(THEOS_PACKAGE_SCHEME),roothide)
LiquidBars_LIBRARIES += roothide
endif

include $(THEOS_MAKE_PATH)/tweak.mk

# backboardd side: registers the custom "dylv.liquidglass.*" Core Animation
# filters (the actual refraction shader). Without it the bars stay flat.
SUBPROJECTS += LiquidAssBackboardd
include $(THEOS_MAKE_PATH)/aggregate.mk
