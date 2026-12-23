PANDOC_TOOLS_ROOT ?= ../pandoc-tools
PANDOC_TOOLS_VERSION := 0.3.0
PANDOC_TOOLS_FOUND := $(shell cat $(PANDOC_TOOLS_ROOT)/VERSION 2>/dev/null)

ifneq ($(PANDOC_TOOLS_FOUND),$(PANDOC_TOOLS_VERSION))
$(error pandoc-tools $(PANDOC_TOOLS_VERSION) is required in $(PANDOC_TOOLS_ROOT) (found: $(or $(PANDOC_TOOLS_FOUND),none)); clone it there at tag v$(PANDOC_TOOLS_VERSION), or set PANDOC_TOOLS_ROOT to its folder)
endif

include meta.mk
export NAME REPOSITORY_URL VERSION

CSS := $(PANDOC_TOOLS_ROOT)/css/default.css
FILTER_DIR := $(PANDOC_TOOLS_ROOT)/filters
TEMPLATE_DIR := $(PANDOC_TOOLS_ROOT)/templates

.DELETE_ON_ERROR:

.PHONY: all
all: build

.PHONY: build
build: check docs

.PHONY: check
check: check-emacs check-headers check-makeinfo check-pandoc

.PHONY: check-emacs
check-emacs:
	@command -v emacs >/dev/null 2>&1 || \
		{ echo "Error: 'emacs' is not installed or not in PATH." >&2; exit 1; }

.PHONY: check-headers
check-headers: | check-emacs
	FILE=$(NAME).el URL=$(REPOSITORY_URL) VERSION=$(VERSION) \
		emacs -Q --batch -l lisp-mnt -l check-headers.el

.PHONY: check-makeinfo
check-makeinfo:
	@command -v makeinfo >/dev/null 2>&1 || \
		{ echo "Error: 'makeinfo' is not installed or not in PATH." >&2; exit 1; }

.PHONY: check-pandoc
check-pandoc:
	@command -v pandoc >/dev/null 2>&1 || \
		{ echo "Error: 'pandoc' is not installed or not in PATH." >&2; exit 1; }

.PHONY: clean
clean:
	$(RM) -f $(NAME).info
	$(RM) -fr docs/build

.PHONY: docs
docs: \
	docs/build/$(NAME).html \
	docs/build/$(NAME).md \
	docs/build/$(NAME).texi \
	$(NAME).info

docs/build/$(NAME).html: \
	Makefile \
	meta.mk \
	$(wildcard $(FILTER_DIR)/*) \
	$(wildcard $(TEMPLATE_DIR)/*) \
	$(CSS) \
	docs/src/$(NAME).md | check-pandoc
	@mkdir -p $(@D)
	pandoc \
		--css $(CSS) \
		--embed-resources \
		--from gfm \
		--lua-filter=$(FILTER_DIR)/replace.lua \
		--lua-filter=$(FILTER_DIR)/toc.lua \
		--metadata name=$(NAME) \
		--metadata repository-url=$(REPOSITORY_URL) \
		--metadata version=$(VERSION) \
		--output $@ \
		--template $(TEMPLATE_DIR)/default.html \
		--to html \
		--wrap none \
		docs/src/$(NAME).md

docs/build/$(NAME).md: \
	Makefile \
	meta.mk \
	$(wildcard $(FILTER_DIR)/*) \
	docs/src/$(NAME).md | check-pandoc
	@mkdir -p $(@D)
	pandoc \
		--from gfm \
		--lua-filter=$(FILTER_DIR)/replace.lua \
		--lua-filter=$(FILTER_DIR)/toc.lua \
		--metadata name=$(NAME) \
		--metadata repository-url=$(REPOSITORY_URL) \
		--metadata version=$(VERSION) \
		--output $@ \
		--to gfm \
		--wrap none \
		docs/src/$(NAME).md

docs/build/$(NAME).texi: \
	Makefile \
	meta.mk \
	$(wildcard $(FILTER_DIR)/*) \
	$(wildcard $(TEMPLATE_DIR)/*) \
	docs/src/$(NAME).md | check-pandoc
	@mkdir -p $(@D)
	pandoc \
		--from gfm \
		--lua-filter=$(FILTER_DIR)/adjust-header-depths.lua \
		--lua-filter=$(FILTER_DIR)/prepare-info.lua \
		--lua-filter=$(FILTER_DIR)/process-kbd.lua \
		--lua-filter=$(FILTER_DIR)/strip-headers.lua \
		--lua-filter=$(FILTER_DIR)/trim-headers.lua \
		--output $@ \
		--template $(TEMPLATE_DIR)/default.texinfo \
		--to texinfo \
		--wrap none \
		docs/src/$(NAME).md

$(NAME).info: docs/build/$(NAME).texi | check-makeinfo
	makeinfo --output $@ docs/build/$(NAME).texi
