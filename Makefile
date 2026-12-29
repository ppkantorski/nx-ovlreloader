#---------------------------------------------------------------------------------
# nx-ovlreloader and Ultrahand Reload: start nx-ovlloader again without a reboot.
#
#   make / make nx      Switch 1: the sysmodule (ovlr.nsp, from ovlr.json) and Ultrahand Reload
#   make ounce          Switch 2: Ultrahand Reload (libounce). There is no sysmodule: kaiHEN
#                       restarts the loader
#   make dist           out/ zipped as ovlr.zip (make ounce dist: ovlr-ounce.zip)
#   make clean          both consoles
#
# Sources: source/ (Switch 1) and source/switch2/. Both consoles write out/, so build one at a
# time. nx-ovlloader's Makefile builds this as its submodule (external/nx-ovlreloader).
#---------------------------------------------------------------------------------
.SUFFIXES:
#---------------------------------------------------------------------------------

ifeq ($(strip $(DEVKITPRO)),)
$(error "Please set DEVKITPRO in your environment. export DEVKITPRO=<path to>/devkitpro")
endif

TOPDIR ?= $(CURDIR)

ifneq ($(filter nx,$(MAKECMDGOALS)),)
ifneq ($(filter ounce,$(MAKECMDGOALS)),)
$(error make nx or make ounce, not both: they write the same out/)
endif
SWITCH2 := 0
else ifneq ($(filter ounce,$(MAKECMDGOALS)),)
SWITCH2 := 1
endif
SWITCH2 ?= 0
export SWITCH2
# Switch 2: LOGGING=1 (or 2) writes how a reload went to /kaihen/ovl-reload.log (off in a release)
LOGGING ?= 0
export LOGGING
ifeq ($(SWITCH2),1)
include $(DEVKITPRO)/libounce/switch2_rules
else
include $(DEVKITPRO)/libnx/switch_rules
endif

#---------------------------------------------------------------------------------
TARGET		:=	ovlr
BUILD		:=	build
BUILD_NRO	:=	build_nro
BUILD_S2	:=	build_switch2
ifeq ($(SWITCH2),1)
SOURCES		:=	source/switch2
else
SOURCES		:=	source
endif
DATA		:=	data
INCLUDES	:=	include
APP_TITLE	:=  Ultrahand Reload
APP_AUTHOR	:=	ppkantorski
APP_VERSION	:=	1.1.0
APP_ICON	:=	icon.jpg
#NO_ICON := 1

#---------------------------------------------------------------------------------
# options for code generation
#---------------------------------------------------------------------------------
ifeq ($(SWITCH2),1)
ARCH	:=	$(SWITCH2_CPU) -mtp=soft -fPIE

CFLAGS := -g -Wall -O2 -ffunction-sections \
          $(ARCH) $(DEFINES)

ifneq ($(filter 1 2,$(LOGGING)),)
CFLAGS	+=	-DRELOAD_LOGGING=1
endif
else
ARCH	:=	-march=armv8-a+crc+crypto -mtune=cortex-a57 -mtp=soft -fPIE

CFLAGS := -g -Wall -Os -ffunction-sections -fdata-sections \
          -fomit-frame-pointer -fno-stack-protector \
          -fno-strict-aliasing -falign-functions=16 \
          -flto -ffat-lto-objects -fuse-linker-plugin \
          $(ARCH) $(DEFINES)
endif

CFLAGS	+=	$(INCLUDE) -D__SWITCH__ -DVERSION=\"v$(APP_VERSION)\"

BUILDING_NRO_DIRECTIVE ?= 0
CFLAGS += -DBUILDING_NRO_DIRECTIVE=$(BUILDING_NRO_DIRECTIVE)

CXXFLAGS	:= $(CFLAGS) -fno-rtti -fno-exceptions
ASFLAGS	:=	-g $(ARCH)

LDFLAGS	=	-specs=$(LIBNX)/switch.specs -g $(ARCH) \
			-Wl,-Map,$(notdir $*.map) -Wl,--gc-sections

LIBS	:= -lnx

LIBDIRS	:= $(PORTLIBS) $(LIBNX)

#---------------------------------------------------------------------------------
# Check if we're in the top-level directory or a build directory
#---------------------------------------------------------------------------------
ifeq ($(notdir $(CURDIR)),$(BUILD))
    IN_BUILD_DIR := 1
else ifeq ($(notdir $(CURDIR)),$(BUILD_NRO))
    IN_BUILD_DIR := 1
else ifeq ($(notdir $(CURDIR)),$(BUILD_S2))
    IN_BUILD_DIR := 1
else
    IN_BUILD_DIR := 0
endif

ifneq ($(IN_BUILD_DIR),1)
#---------------------------------------------------------------------------------
# Top-level directory - set up recursive make
#---------------------------------------------------------------------------------

export TOPDIR	:=	$(CURDIR)
export VPATH	:=	$(foreach dir,$(SOURCES),$(CURDIR)/$(dir)) \
			$(foreach dir,$(DATA),$(CURDIR)/$(dir))

CFILES		:=	$(foreach dir,$(SOURCES),$(notdir $(wildcard $(dir)/*.c)))
CPPFILES	:=	$(foreach dir,$(SOURCES),$(notdir $(wildcard $(dir)/*.cpp)))
SFILES		:=	$(foreach dir,$(SOURCES),$(notdir $(wildcard $(dir)/*.s)))
BINFILES	:=	$(foreach dir,$(DATA),$(notdir $(wildcard $(dir)/*.*)))

ifeq ($(strip $(CPPFILES)),)
	export LD	:=	$(CC)
else
	export LD	:=	$(CXX)
endif

export OFILES_BIN	:=	$(addsuffix .o,$(BINFILES))
export OFILES_SRC	:=	$(CPPFILES:.cpp=.o) $(CFILES:.c=.o) $(SFILES:.s=.o)
export OFILES 		:=	$(OFILES_BIN) $(OFILES_SRC)
export HFILES_BIN	:=	$(addsuffix .h,$(subst .,_,$(BINFILES)))

export INCLUDE	:=	$(foreach dir,$(INCLUDES),-I$(CURDIR)/$(dir)) \
			$(foreach dir,$(LIBDIRS),-I$(dir)/include) \
			-I$(CURDIR)/$(BUILD)
export LIBPATHS	:=	$(foreach dir,$(LIBDIRS),-L$(dir)/lib)

export APP_TITLE
export APP_AUTHOR
export APP_VERSION
export APP_ICON

ifeq ($(strip $(CONFIG_JSON)),)
	jsons := $(wildcard *.json)
	ifneq (,$(findstring $(TARGET).json,$(jsons)))
		export APP_JSON := $(TOPDIR)/$(TARGET).json
	else
		ifneq (,$(findstring config.json,$(jsons)))
			export APP_JSON := $(TOPDIR)/config.json
		endif
	endif
else
	export APP_JSON := $(TOPDIR)/$(CONFIG_JSON)
endif

.PHONY: all clean dist sysmodule nro nro_switch2 nx ounce

#---------------------------------------------------------------------------------
ifeq ($(SWITCH2),1)
all: nro_switch2
	@echo "Build complete! (Switch 2)"
else
all: sysmodule nro
	@echo "Build complete!"
endif

# nx / ounce: build for that console; next to dist or clean they only pick it (SWITCH2, above)
nx ounce: $(if $(filter-out nx ounce,$(MAKECMDGOALS)),,all)
	@:

sysmodule:
	@echo "Building sys-module..."
	@[ -d $(BUILD) ] || mkdir -p $(BUILD)
	@$(MAKE) --no-print-directory -C $(BUILD) -f $(CURDIR)/Makefile BUILDING_NRO_DIRECTIVE=0 DEPSDIR=$(CURDIR)/$(BUILD) OUTPUT=$(CURDIR)/$(BUILD)/$(TARGET)
	@echo "Creating sys-module package..."
	@rm -rf out/atmosphere
	@mkdir -p out/atmosphere/contents/420000000007E51B
	@cp $(BUILD)/$(TARGET).nsp out/atmosphere/contents/420000000007E51B/exefs.nsp
	@echo "Sys-module package created in out/atmosphere/"

nro:
	@echo "Building NRO..."
	@[ -d $(BUILD_NRO) ] || mkdir -p $(BUILD_NRO)
	@$(MAKE) --no-print-directory -C $(BUILD_NRO) -f $(CURDIR)/Makefile BUILDING_NRO_DIRECTIVE=1 DEPSDIR=$(CURDIR)/$(BUILD_NRO) OUTPUT=$(CURDIR)/$(BUILD_NRO)/$(TARGET)
	@echo "Creating NRO package..."
	@mkdir -p out/switch/Ultrahand-Reload
	@cp $(BUILD_NRO)/$(TARGET).nro out/switch/Ultrahand-Reload/Ultrahand-Reload.nro
	@echo "NRO package created in out/switch/Ultrahand-Reload/"

nro_switch2:
	@echo "Building NRO (Switch 2)..."
	@[ -d $(BUILD_S2) ] || mkdir -p $(BUILD_S2)
	@$(MAKE) --no-print-directory -C $(BUILD_S2) -f $(CURDIR)/Makefile BUILDING_NRO_DIRECTIVE=1 DEPSDIR=$(CURDIR)/$(BUILD_S2) OUTPUT=$(CURDIR)/$(BUILD_S2)/$(TARGET)
	@echo "Creating NRO package..."
	@rm -rf out/
	@mkdir -p out/switch/Ultrahand-Reload
	@cp $(BUILD_S2)/$(TARGET).nro out/switch/Ultrahand-Reload/Ultrahand-Reload.nro
	@echo "NRO package created in out/switch/Ultrahand-Reload/"

#---------------------------------------------------------------------------------
clean:
	@echo clean ...
	@rm -fr $(BUILD) $(BUILD_NRO) $(BUILD_S2) $(TARGET).nsp $(TARGET).nso $(TARGET).npdm $(TARGET).elf $(TARGET).nacp $(TARGET).nro
	@rm -rf out/
	@rm -f $(TARGET).zip $(TARGET)-ounce.zip

#---------------------------------------------------------------------------------
DIST_ZIP	:=	$(TARGET)$(if $(filter 1,$(SWITCH2)),-ounce).zip

dist: all
	@echo making dist ...
	@rm -f $(DIST_ZIP)
	@cd out; zip -r -X ../$(DIST_ZIP) ./* -x "*.DS_Store"; cd ../
	@echo "Distribution package created: $(DIST_ZIP)"

#---------------------------------------------------------------------------------
else
#---------------------------------------------------------------------------------
# Inside build directory - do actual compilation
#---------------------------------------------------------------------------------

.PHONY: all

export DEPSDIR
DEPENDS	:=	$(OFILES:.o=.d)

#---------------------------------------------------------------------------------
# Conditional build based on BUILDING_NRO_DIRECTIVE
#---------------------------------------------------------------------------------
ifeq ($(BUILDING_NRO_DIRECTIVE),1)
# NRO build
all	:	$(OUTPUT).nro

$(OUTPUT).nacp:
	@echo "Creating NACP with metadata..."
	@nacptool --create "$(APP_TITLE)" "$(APP_AUTHOR)" "$(APP_VERSION)" $@

$(OUTPUT).nro: $(OUTPUT).elf $(OUTPUT).nacp
	@echo "Building $(OUTPUT).nro..."
	@elf2nro $< $@ --nacp=$(OUTPUT).nacp --icon=$(TOPDIR)/$(APP_ICON)

else
# Sys-module build (NSP)
all	:	$(OUTPUT).nsp

$(OUTPUT).nsp	:	$(OUTPUT).nso $(OUTPUT).npdm

$(OUTPUT).nso	:	$(OUTPUT).elf

endif

#---------------------------------------------------------------------------------
# Common rules for both build types
#---------------------------------------------------------------------------------
$(OUTPUT).elf	:	$(OFILES)

$(OFILES_SRC)	: $(HFILES_BIN)

#---------------------------------------------------------------------------------
%.bin.o	%_bin.h :	%.bin
	@echo $(notdir $<)
	@$(bin2o)

-include $(DEPENDS)

#---------------------------------------------------------------------------------------
endif
#---------------------------------------------------------------------------------------
