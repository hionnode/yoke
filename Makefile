PREFIX ?= $(HOME)/.local
BINDIR := $(PREFIX)/bin
LIBDIR := $(PREFIX)/lib/yoke
CONFDIR := $(HOME)/.config/yoke

SCRIPTS := $(wildcard bin/*)
LIBS := $(wildcard lib/*.sh)

.PHONY: all install uninstall test lint check-syntax

all: lint check-syntax test

install:
	@mkdir -p $(BINDIR) $(LIBDIR) $(CONFDIR)
	@for f in $(SCRIPTS); do \
		install -m 755 $$f $(BINDIR)/$$(basename $$f); \
	done
	@for f in $(LIBS); do \
		install -m 644 $$f $(LIBDIR)/$$(basename $$f); \
	done
	@if [ ! -f $(CONFDIR)/config ]; then \
		install -m 644 config/config.example $(CONFDIR)/config; \
	fi
	@echo "Installed yoke to $(BINDIR)"

uninstall:
	@rm -f $(BINDIR)/yoke $(BINDIR)/yoke-init $(BINDIR)/yoke-worktree
	@rm -rf $(LIBDIR)
	@echo "Uninstalled yoke from $(BINDIR)"

test:
	@bash tests/run_tests.sh

lint:
	@echo "Running ShellCheck..."
	@shellcheck bin/* lib/*.sh
	@echo "ShellCheck passed."

check-syntax:
	@echo "Checking syntax..."
	@for f in bin/* lib/*.sh; do \
		bash -n "$$f" || exit 1; \
	done
	@echo "Syntax check passed."
