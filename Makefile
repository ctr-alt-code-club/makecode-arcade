# Ctrl Alt Code's check (development/WORKFLOW.md): our own files only.
# Microsoft's own build and tests are `npm run build` and pxt's.
export CHECK_START := $(shell date +%s)
T := ../development/checks/timed
H := ../development/checks/host
OURS := release.sh scripts/release-test.sh githooks/pre-commit githooks/pre-push

check:
	$(T) "Standard checks" ../development/checks/common --fork
	$(T) "Shell lint" $(H) shellcheck --severity=warning $(OURS)
	$(T) "Tests" scripts/release-test.sh

.PHONY: check
