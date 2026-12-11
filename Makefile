# outcrop: DigitalOcean from Nix data through bedrock. `make` or `make help` lists the targets.
SHELL := bash
.SHELLFLAGS := -euo pipefail -c
.DELETE_ON_ERROR:
.DEFAULT_GOAL := help
.SUFFIXES:
MAKEFLAGS += --warn-undefined-variables --no-builtin-rules --no-print-directory

# Every build and test runs at low CPU and IO priority, so the desktop stays usable while
# worktrees build. LOWPRIO=0 turns it off (benchmarks).
LOWPRIO ?= 1
ifeq ($(LOWPRIO),1)
$(shell renice -n 19 -p $$PPID >/dev/null 2>&1; ionice -c 3 -p $$PPID >/dev/null 2>&1)
endif
# Use the dev shell when not in it already.
ifeq ($(IN_NIX_SHELL),)
DEV ?= nix develop -c
else
DEV ?=
endif

NIX_FILES = git ls-files -z '*.nix'

# `make <verb> <noun>`, for example `make check format`: the noun is a word of its own, so target
# names have no - or _. The noun alone does nothing.
NOUNS = format
NOUN := $(firstword $(filter $(NOUNS),$(MAKECMDGOALS)))
.PHONY: $(NOUNS)
$(NOUNS): ; @:

.PHONY: help
help: ## Show the targets
	@awk 'BEGIN {FS = ":.*##"} /^##@/ {printf "\n%s\n", substr($$0, 5)} /^[a-z0-9\/]+:.*##/ {sub("/", " ", $$1); printf "  %-16s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

##@ Build
.PHONY: build clean
build: ## Build the outcrop package
	nix build --no-link .#outcrop

clean: ## Remove result links
	rm -f result result-*

##@ Quality
.PHONY: fmt lint
fmt: ## Format Nix files
	$(NIX_FILES) | xargs -0r $(DEV) nixfmt

check/format: ## Check Nix format
	$(NIX_FILES) | xargs -0r $(DEV) nixfmt --check

lint: ## statix, deadnix
	$(DEV) statix check .
	$(NIX_FILES) | xargs -0r $(DEV) deadnix --fail

##@ Tests
.PHONY: test
test: ## Fixture tests, golden files, tofu validate
	$(DEV) tests/run.sh

##@ Aggregate
.PHONY: quick check
quick: check/format ## No-build checks, seconds

# `make check` is the merge gate; `make check format` runs one part of it.
ifeq ($(NOUN),)
check: quick ## The merge gate
	$(MAKE) -j3 --output-sync=target lint test build
else
check: check/$(NOUN)
endif
