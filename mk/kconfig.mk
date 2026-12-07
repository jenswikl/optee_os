# SPDX-License-Identifier: BSD-2-Clause
#
# Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
#
# Kconfig freeze point, included from mk/config.mk.
#
# At this point all the configuration inputs are known: make arguments, the
# $(CFG_OPTEE_CONFIG) file, the environment and the platform conf.mk. The
# symbols defined in the top-level Kconfig file are evaluated from these
# inputs by scripts/kconfig_freeze.py, which generates
# $(out-dir)/kconfig/frozen.mk:
#  - symbols already set in make are left untouched, but their value must be
#    valid for Kconfig and must be what Kconfig evaluates them to, or the
#    build stops;
#  - symbols not set in make get their Kconfig default value, if any.
#
# A Kconfig symbol must not be modified after this point. This is checked by
# kconfig-check-frozen, at the end of the top-level Makefile.

kconfig-frozen-mk := $(out-dir)/kconfig/frozen.mk

_kconfig-sq = '$(subst ','\'',$(1))'

_kconfig-out := $(shell $(PYTHON3) $(SCRIPTS_DIR)/kconfig_freeze.py \
	--srctree . --out $(kconfig-frozen-mk) \
	$(foreach v,ARCH PLATFORM PLATFORM_FLAVOR COMPILER, \
		--macro $(call _kconfig-sq,$(v)=$(strip $($(v))))) \
	$(foreach v,$(sort $(filter CFG_%,$(.VARIABLES))), \
		$(call _kconfig-sq,$(v)=$(strip $($(v))))) \
	|| echo KCONFIG-FREEZE-FAILED)
ifneq (,$(filter KCONFIG-FREEZE-FAILED,$(_kconfig-out)))
$(error Kconfig evaluation failed)
endif

include $(kconfig-frozen-mk)

_kconfig-state = $(if $(filter undefined,$(flavor $(1))),undefined,'$(strip $($(1)))')

# Snapshot of the frozen symbols
$(foreach s,$(kconfig-syms), \
	$(eval kconfig-frozen-$(s) := $$(call _kconfig-state,$(s))))

cleanfiles += $(kconfig-frozen-mk)

_kconfig-streq = $(if $(subst x$(1),,x$(2))$(subst x$(2),,x$(1)),,y)

# Stop if a frozen symbol was modified after the freeze point
define kconfig-check-frozen
$(foreach s,$(kconfig-syms),
	$(if $(call _kconfig-streq,$(kconfig-frozen-$(s)),$(call _kconfig-state,$(s))),,
		$(error $(s) is a Kconfig symbol and cannot be modified after the Kconfig freeze point (was $(kconfig-frozen-$(s)), is now $(call _kconfig-state,$(s))$(if $(filter undefined,$(origin $(s))),, from $(origin $(s)))))))
endef
