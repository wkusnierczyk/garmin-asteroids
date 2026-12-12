# The game's build, adapted from the sibling faces'. make help lists the targets and the
# variables.
#
# CIQ_HOME and SDK_BIN are macOS defaults read from the SDK manager's own pointer, so they
# follow whichever SDK is selected there and no version is written down here; on Linux (CI), or
# for a pinned SDK, pass SDK_BIN=/path/to/sdk/bin.
## The SDK manager's directory: SDK_BIN's default, and the devices sideload knows
CIQ_HOME ?= $(HOME)/Library/Application Support/Garmin/ConnectIQ
# Trailing slashes are stripped in the shell: make's own text functions split on whitespace,
# which the macOS path contains.
## The Connect IQ SDK's bin directory, for every target that runs the SDK locally
SDK_BIN  ?= $(shell sed -e 's:/*$$::' "$(CIQ_HOME)/current-sdk.cfg" 2>/dev/null)/bin
# Beside the main checkout, resolved through git's common directory, which is the main
# checkout's .git from any worktree, where a plain ../ would point inside the repository.
MAIN_CHECKOUT := $(shell d=$$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null) && dirname "$$d")
## The developer key every local build signs with
DEV_KEY  ?= $(if $(MAIN_CHECKOUT),$(MAIN_CHECKOUT),.)/../garmin-keys/developer_key
## The product to build for, one of the manifest's
DEVICE   ?= epix2pro47mm

# Which build: dev, the development build with a Lite/Premium switch and instruments; lite, the
# free edition; premium, the paid one. Each has its own jungle, manifest (and so application id)
# and output name. The development build is the default, so a slip never builds the paid one
# (design/DESIGN.md, 17.1). From the command line only: an EDITION exported in the shell would
# otherwise silently build another app.
## dev, the development build; lite, the free edition; or premium, the paid one
EDITION ?= dev
ifneq ($(findstring environment,$(origin EDITION)),)
  override EDITION := dev
endif
APP_dev := RockitsDev
APP_lite := Rockits
APP_premium := RockitsPremium
APP := $(APP_$(EDITION))
ifeq ($(APP),)
  $(error EDITION must be dev, lite or premium, not "$(EDITION)")
endif
MANIFEST := $(if $(filter lite,$(EDITION)),manifest.xml,manifest-$(EDITION).xml)
# The build's jungle comes last, always: it appends its exclusions (monkey.jungle).
JUNGLES := monkey.jungle;$(EDITION).jungle
OUTPUT  := $(APP).prg
## 1 builds a release .prg, as export does: no debug information, comparable byte for byte
RELEASE ?=
# Held in a variable so that make -n does not run the sub-make.
SUBMAKE := $(MAKE)

# The edition's version, read from its manifest, the one record of it: MAJOR.MINOR.PATCH from
# exactly one <iq:application> tag, or nothing, which every build refuses.
override APP_VERSION = $(shell tr '\n\r\t' '   ' < "$(MANIFEST)" \
  | grep -oE '<iq:application[[:space:]][^>]*>' \
  | awk '{ tag = $$0 } END { if (NR == 1) print tag }' \
  | sed -nE 's/.*[[:space:]]version="((0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*))".*/\1/p')
## The directory export writes the bundle to
EXPORT_DIR ?= export
EXPORT = $(EXPORT_DIR)/$(APP)-$(APP_VERSION).iq
# monkeyc names the .prg files inside a bundle after the bundle, so it is built as <app>.iq
# here and renamed after.
EXPORT_STAGE = $(EXPORT_DIR)/.stage/$(APP)
# The About page shows the version installed on the watch and the commit it was built from, and
# an app can read neither for itself. So every build first writes both into a string resource,
# which the edition's jungle puts after the fallbacks in resources/strings. The commit, not the
# day, so that a build is a function of its commit: the first seven hex digits of HEAD, with
# -dirty after it when the tree differs. safe.directory because CI's container jobs run as
# another user than the checkout's owner.
#
# APP_COMMIT can be given on the command line, so recipes read it from the environment and check
# its shape with case, which matches the whole value. The stamp is written beside its place and
# renamed into it, so that parallel recipes never compile a half-written one.
STAMP := $(EDITION)/resources-stamp/strings/stamp.xml
GIT := git -c safe.directory="$(CURDIR)"
APP_COMMIT := $(shell commit=$$($(GIT) rev-parse HEAD 2>/dev/null | cut -c1-7); \
  test -z "$$commit" || { test -z "$$($(GIT) status --porcelain 2>/dev/null)" && echo "$$commit" || \
  echo "$$commit-dirty"; })
export APP_COMMIT
# Spelt out: a range such as [a-f] matches capitals too in some locales, macOS's among them.
HEXDIGIT := [0123456789abcdef]
HEX := $(HEXDIGIT)$(HEXDIGIT)$(HEXDIGIT)$(HEXDIGIT)$(HEXDIGIT)$(HEXDIGIT)$(HEXDIGIT)
define stamp
@test -n "$(APP_VERSION)" || { echo "No MAJOR.MINOR.PATCH application version found in $(MANIFEST)."; exit 1; }
@test -n "$$APP_COMMIT" || { echo "No git commit to stamp into the About page: build from a git checkout."; exit 1; }
@case "$$APP_COMMIT" in $(HEX) | $(HEX)-dirty) ;; *) \
  echo "APP_COMMIT must be seven hex digits, with -dirty or not, not \"$$APP_COMMIT\"."; exit 1 ;; esac
@mkdir -p $(dir $(STAMP)) && printf '%s\n' \
  '<!-- Written by make before every build; see STAMP in the Makefile. -->' \
  '<resources>' \
  '    <string id="AppVersion">$(APP_VERSION)</string>' \
  "    <string id=\"AppCommit\">$$APP_COMMIT</string>" \
  '</resources>' > $(STAMP).$$$$ && mv -f $(STAMP).$$$$ $(STAMP)
endef

MONKEYC   = "$(SDK_BIN)/monkeyc"
MONKEYDO  = "$(SDK_BIN)/monkeydo"
CONNECTIQ = "$(SDK_BIN)/connectiq"

# Checked in the recipes, not at parse time, so clean, check and help work without an SDK.
define require_sdk
@test -x "$(SDK_BIN)/monkeyc" || { \
  echo "Connect IQ SDK not found at \"$(SDK_BIN)\"."; \
  echo "Open the SDK manager and select an SDK, or override:"; \
  echo "  make $@ SDK_BIN=/path/to/sdk/bin"; \
  exit 1; }
endef

define require_key
@test -f "$(DEV_KEY)" || { \
  echo "No developer key at \"$(DEV_KEY)\"."; \
  echo "Pass its path:  make $@ DEV_KEY=/path/to/developer_key"; \
  exit 1; }
endef

# -w: warn, -y: private key, -d: device, -f: jungle files, -o: output. export packages every
# product in the manifest (-e, no -d) and strips debug information (-r).
BUILD_FLAGS  := -w -y "$(DEV_KEY)" -d $(DEVICE) -f "$(JUNGLES)" $(if $(RELEASE),-r,)
TEST_FLAGS   := -w -y "$(DEV_KEY)" -d $(DEVICE) -f "$(JUNGLES)" --unit-test
EXPORT_FLAGS := -e -r -w -y "$(DEV_KEY)" -f "$(JUNGLES)"

.PHONY: all build sim run test sideload export mip check-mip device-table check-device-table gate golden check-golden icons check-icons graphics preview \
        check check-manifests check-settings check-touch check-lite check-store check-bundle check-release test-release \
        test-sideload check-snippets test-snippets clean help check-help

## The default: build [DEVICE EDITION DEV_KEY]
all: build

## Build the .prg for DEVICE and EDITION [DEVICE EDITION DEV_KEY RELEASE]
build:
	$(require_sdk)
	$(require_key)
	$(stamp)
	@echo "Building $(EDITION) for $(DEVICE)..."
	@$(MONKEYC) $(BUILD_FLAGS) -o $(OUTPUT)
	@echo "Build complete: $(OUTPUT)"

# The simulator is shared with other sessions: one that answers is used, whoever started it;
# one is started only when none answers; none is ever stopped here (tools/sim.sh).
## Start the simulator unless one answers on ports 1234 to 1238
sim:
	$(require_sdk)
	@tools/sim.sh start $(CONNECTIQ)

## Build and load into the simulator (stays attached; Ctrl-C to stop) [DEVICE EDITION DEV_KEY]
run: build sim
	@$(MONKEYDO) $(OUTPUT) $(DEVICE)

# monkeydo exits 1 whether the suite passes or fails, so its status carries nothing: the summary
# line in the first column, "PASSED (passed=N, ...)", is the signal. The output is streamed
# through tee, so a slow run shows where it is. One edition at a time: there is one simulator.
## Run the (:test) functions in the simulator [DEVICE EDITION DEV_KEY]
test:
	$(require_sdk)
	$(require_key)
	$(stamp)
	@echo "Running the $(EDITION) unit tests on $(DEVICE)..."
	@mkdir -p gen
	@$(MONKEYC) $(TEST_FLAGS) -o test_build.prg
	@$(SUBMAKE) --no-print-directory sim
	@$(MONKEYDO) test_build.prg $(DEVICE) -t 2>&1 | tee gen/test.log; \
	  grep -qE '^PASSED \(' gen/test.log || { echo "Unit tests did not report PASSED."; exit 1; }

# make sideload does not give up on a watch that is slow to show up: one just plugged in or
# restarted can take tens of seconds to offer MTP, and the first access can fail.
## Seconds sideload waits for a watch to appear
WAIT    ?= 300
## Seconds between sideload's looks for a watch
EVERY   ?= 5
## Attempts at detecting the watch, and at installing
TRIES   ?= 6
## Seconds before the second attempt, doubled each time
BACKOFF ?= 5

# The device is read off the watch rather than assumed: a .prg built for another product
# installs without complaint and fails once the watch runs it. An explicit DEVICE must be the
# watch identified, or, if the watch answers but cannot be identified, is built for as asked.
# The development build also gets its log file, which the watch writes to only if it is there.
## Build for the connected watch, or for DEVICE if it cannot be identified, and copy it over USB, retrying with backoff (MTP; brew install libmtp) [DEVICE EDITION DEV_KEY WAIT EVERY TRIES BACKOFF CIQ_HOME]
sideload:
	$(require_sdk)
	$(require_key)
	@tools/sideload.sh wait "$(WAIT)" "$(EVERY)" || exit 1
	@n=1; gap=$(BACKOFF); asked=; test "$(origin DEVICE)" = file || asked="$(DEVICE)"; \
	while :; do \
	  watch=$$(CIQ_HOME="$(CIQ_HOME)" tools/sideload.sh detect) && rc=0 || rc=$$?; \
	  test $$rc -ne 0 || break; \
	  if [ $$rc -ne 2 ] && [ -n "$$asked" ]; then watch=; break; fi; \
	  test $$n -lt $(TRIES) || { echo "The watch did not answer after $(TRIES) attempts."; exit 1; }; \
	  echo "Detect attempt $$n of $(TRIES) failed; trying again in $${gap}s."; \
	  sleep $$gap; n=$$((n+1)); gap=$$((gap*2)); \
	done; \
	if [ -z "$$watch" ]; then \
	  watch=$$asked; \
	  echo "Building for DEVICE=$$watch as asked; the watch could not confirm it."; \
	elif [ -n "$$asked" ] && [ "$$watch" != "$$asked" ]; then \
	  echo "DEVICE=$$asked was asked for, but the watch is a $$watch."; \
	  echo "A .prg built for another product fails on the watch, not at install time,"; \
	  echo "so this is refused. Drop DEVICE to build for the watch."; \
	  exit 1; \
	else \
	  echo "Watch detected: $$watch"; \
	fi; \
	grep -q '<iq:product id="'"$$watch"'"/>' $(MANIFEST) || { echo "$(MANIFEST) does not list $$watch."; exit 1; }; \
	$(SUBMAKE) --no-print-directory build DEVICE=$$watch || exit 1; \
	n=1; gap=$(BACKOFF); \
	until tools/sideload.sh install $(OUTPUT); do \
	  test $$n -lt $(TRIES) || { echo "Install failed after $(TRIES) attempts."; exit 1; }; \
	  echo "Install attempt $$n of $(TRIES) failed; trying again in $${gap}s."; \
	  sleep $$gap; n=$$((n+1)); gap=$$((gap*2)); \
	done; \
	test "$(EDITION)" = dev || exit 0; \
	n=1; gap=$(BACKOFF); \
	while :; do \
	  tools/sideload.sh log "$(APP).TXT" && rc=0 || rc=$$?; \
	  test $$rc -ne 0 || break; \
	  test $$rc -eq 2 || { echo "$(OUTPUT) is installed, but its device log was not created (above)."; exit 1; }; \
	  test $$n -lt $(TRIES) || { echo "$(OUTPUT) is installed, but the watch did not answer the device log step."; exit 1; }; \
	  echo "Device log attempt $$n of $(TRIES) found no watch; trying again in $${gap}s."; \
	  sleep $$gap; n=$$((n+1)); gap=$$((gap*2)); \
	done

# The store bundle: one signed .iq with a .prg for every product the manifest names. The old
# bundle is deleted before the build, so a failed one cannot leave it at the path an upload is
# taken from. monkeyc's exit status crosses the pipe as a sentinel awk exits with.
EXPORT_STATUS := __monkeyc_status__:

## Build the signed .iq store bundle for EDITION [EDITION DEV_KEY EXPORT_DIR]
export:
	@test -n "$(APP_VERSION)" || { echo "No MAJOR.MINOR.PATCH application version found in $(MANIFEST)."; exit 1; }
	@python3 tools/check-manifests.py >/dev/null || { \
	  echo "The manifests fail make check-manifests: run it for the details."; exit 1; }
	@test "$(EDITION)" != dev || { echo "The development build is sideloaded, never exported: pass EDITION=lite or EDITION=premium."; exit 1; }
	$(require_sdk)
	$(require_key)
	$(stamp)
	@rm -f "$(EXPORT)"
	@echo "Exporting $(EXPORT) for every product in $(MANIFEST)..."
	@rm -rf "$(EXPORT_STAGE)" && mkdir -p "$(EXPORT_STAGE)"
	@{ $(MONKEYC) $(EXPORT_FLAGS) -o "$(EXPORT_STAGE)/$(APP).iq"; echo "$(EXPORT_STATUS)$$?"; } | awk -v s='$(EXPORT_STATUS)' '\
	  (i = index($$0, s)) > 0 { if (i > 1) print substr($$0, 1, i - 1); \
	    status = substr($$0, i + length(s)); fflush(); next } \
	  { print; fflush() } \
	  END { exit status + 0 }'
	@mv "$(EXPORT_STAGE)/$(APP).iq" "$(EXPORT)"
	@echo "Export complete: $(EXPORT)"

# The golden values come from the browser simulator in design/simulator, run in headless Chrome.
## Write the golden values the tests hold the game to (needs Chrome)
golden:
	@python3 tools/make-golden.py

## Check that the golden values are what the simulator gives (needs Chrome)
check-golden:
	@python3 tools/make-golden.py --check

# The launcher icons: each product's size, and the mapping in monkey.jungle, come from the device
# definitions by garmin-graphics-generator, with tools/launcher_icon.py drawing.
## garmin-graphics-generator's virtual environment
GRAPHICS_VENV ?= $(HOME)/.local/share/venvs/garmin-graphics-generator
## The Python icons, check-icons, graphics and preview run in: GRAPHICS_VENV's, else python3
GRAPHICS_PYTHON ?= $(shell test -x "$(GRAPHICS_VENV)/bin/python" && printf '%s' "$(GRAPHICS_VENV)/bin/python" || echo python3)
## The device definitions icons and check-icons read; empty: the tool's default, macOS's
ICON_DEVICES ?=
ICONS_TOOL = "$(GRAPHICS_PYTHON)" -c 'import sys; from garmin_graphics_generator.cli import main; \
  sys.argv[0] = "garmin-graphics-generator"; sys.exit(main())'
ICONS_DEVICES = $(if $(ICON_DEVICES),--devices-directory "$(ICON_DEVICES)",)
ICONS_README := --readme docs/devices.md --readme-anchor 'Each product is mapped to the icon its device asks for'
# Premium's icons are Lite's with the star (render_premium): an icon root of their own, mapped in
# premium.jungle, which the Premium build reads after monkey.jungle, and a fallback of their own.
# Lite's call writes the README table; Premium's check holds its mapping to the same table.
PREMIUM_ICONS := -R tools/launcher_icon.py:render_premium --manifest manifest-premium.xml \
  --jungle premium.jungle --icon-root premium --fallback-icon premium/resources-base/drawables/launcher_icon.png

## Draw the launcher icons of both editions, their mappings in the jungles and the store covers [GRAPHICS_PYTHON]
icons:
	@$(ICONS_TOOL) icons -R tools/launcher_icon.py $(ICONS_README)
	@echo "Drawing Premium's launcher icons..."
	@$(ICONS_TOOL) icons $(PREMIUM_ICONS)
	@echo "Drawing the store covers..."
	@"$(GRAPHICS_PYTHON)" tools/launcher_icon.py cover

## Check the launcher icons of both editions, their mappings and the store covers [GRAPHICS_PYTHON ICON_DEVICES]
check-icons:
	@$(ICONS_TOOL) icons -R tools/launcher_icon.py $(ICONS_README) $(ICONS_DEVICES) --check
	@echo "Checking Premium's launcher icons..."
	@$(ICONS_TOOL) icons $(PREMIUM_ICONS) $(ICONS_README) $(ICONS_DEVICES) --check
	@echo "Checking Premium's icons' and the store covers' pixels..."
	@"$(GRAPHICS_PYTHON)" tools/launcher_icon.py check

# The store gallery, the raw capture and the draft hero of each edition, from scenes the game draws
# in the simulator in a container (tools/make-graphics.py): Docker and the private tester image.
# Run it again whenever what the game draws changes: nothing reports the images stale.
## The container platform graphics and preview run in; the tester image is amd64 only
PLATFORM ?= linux/amd64
# From the command line only, as EDITION: a value exported in the shell is not a choice made here.
ifneq ($(findstring environment,$(origin PLATFORM)),)
  override PLATFORM := linux/amd64
endif

## Capture the store images into store/<edition>/graphics (Docker) [GRAPHICS_PYTHON PLATFORM]
graphics:
	@"$(GRAPHICS_PYTHON)" tools/make-graphics.py $(if $(PLATFORM),--platform $(PLATFORM),)

## The same scenes at full size, on a contact sheet in .dev/scratchpad/preview (Docker) [DEVICE GRAPHICS_PYTHON PLATFORM]
preview:
	@"$(GRAPHICS_PYTHON)" tools/make-graphics.py --preview .dev/scratchpad/preview -d $(DEVICE) \
	  $(if $(PLATFORM),--platform $(PLATFORM),)

# The 64-colour MIP screens get a palette of their own, chosen per product at build time: this
# writes one resourcePath line for each into monkey.jungle. Needs the device definitions.
## Rewrite monkey.jungle's mapping of the MIP products to resources-mip
mip:
	@python3 tools/mip-jungle.py --write

## Check monkey.jungle's mapping of the MIP products (needs the device definitions)
check-mip:
	@python3 tools/mip-jungle.py

# The table of supported watches in docs/devices.md, one row per product in the manifest, from the
# device definitions.
## Rewrite the table of supported watches in docs/devices.md
device-table:
	@python3 tools/device-table.py --write

## Check the table of supported watches in docs/devices.md (needs the device definitions)
check-device-table:
	@python3 tools/device-table.py

# The playbook's device gate, for the game (tools/device-gate.sh): the worst-case frame on the
# weakest product listed, within 75 % of its watchdog and memory. It changes the device definitions
# while it runs, so it runs in the tester container only: CI's gate job, or the image locally.
## The product the gate runs on; empty: the manifest's with the least watchdog, then memory
GATE_DEVICE ?=
## Run the worst-case frame on GATE_DEVICE within 75 % of its limits (tester container only) [GATE_DEVICE DEV_KEY]
gate:
	$(require_sdk)
	$(require_key)
	@tools/device-gate.sh "$(SDK_BIN)" "$(DEV_KEY)" $(GATE_DEVICE)

## Check that the manifests carry their pinned ids and agree on everything they share
check-manifests:
	@echo "Checking the manifests..."
	@python3 tools/check-manifests.py

## Check the settings' properties, phone screen and menu rows against the design's table
check-settings:
	@python3 tools/check-settings.py

# Lite's release build must not depend on any Premium-only or development-only file.
## Check that Lite's release .prg is the same without the Premium and development files [DEVICE DEV_KEY]
check-lite:
	$(require_sdk)
	$(require_key)
	@SDK_BIN="$(SDK_BIN)" DEV_KEY="$(DEV_KEY)" tools/check-lite-invariant.sh $(DEVICE)

# The three builds under their own names, as releases, since those are what ship.
define store_builds
@mkdir -p bin
@for e in lite premium dev; do \
  $(SUBMAKE) --no-print-directory build EDITION=$$e RELEASE=1 OUTPUT=bin/store-$$e.prg >/dev/null || exit 1; done
endef

## Check that no store build holds anything of the development build, nor Lite of Premium [DEVICE DEV_KEY]
check-store:
	$(store_builds)
	@echo "Checking the store builds..."
	@python3 tools/check-store.py bin/store-lite.prg bin/store-premium.prg bin/store-dev.prg

# The same search on the signed bundle make export wrote, the very file that goes to the store, with
# the three release builds as its controls: release.yml runs it before it attaches a bundle. The
# bundle's name must be a store edition's and its id that edition's manifest's.
## The bundle check-bundle opens: export/Rockits-<version>.iq or export/RockitsPremium-<version>.iq
BUNDLE ?=
# From the command line only, as EDITION: a value exported in the shell is not a choice made here.
ifneq ($(findstring environment,$(origin BUNDLE)),)
  override BUNDLE :=
endif
## Check a store bundle's name and id, and that it holds nothing of the development build, nor Lite of Premium [BUNDLE DEVICE DEV_KEY]
check-bundle:
	@test -n "$(BUNDLE)" || { echo "Name the bundle:  make check-bundle BUNDLE=export/Rockits-x.y.z.iq"; exit 1; }
	@test -f "$(BUNDLE)" || { echo "No bundle at \"$(BUNDLE)\": make export EDITION=lite or EDITION=premium first."; exit 1; }
	$(store_builds)
	@echo "Checking $(BUNDLE)..."
	@python3 tools/check-store.py --bundle "$(BUNDLE)" bin/store-lite.prg bin/store-premium.prg bin/store-dev.prg

# What release.yml checks before it builds anything, run here before the tag exists: no released
# edition's manifest (manifest.xml, manifest-premium.xml) is ahead of the version, CHANGELOG.md has
# a dated section for it, and store/<edition>/ has each edition's description and, for an edition at
# that version, its What's New. On success it prints the notes the draft release would get, naming
# both bundles. Pure Python, no SDK.
## The release check-release checks: x.y.z, without the tag's v
VERSION ?=
ifneq ($(findstring environment,$(origin VERSION)),)
  override VERSION :=
endif
## Check that a release could be tagged: the manifests, CHANGELOG.md and the store texts [VERSION]
check-release:
	@test -n "$(VERSION)" || { echo "Name the release:  make check-release VERSION=x.y.z"; exit 1; }
	@python3 tools/release-notes.py "v$(VERSION)"

# tools/release-notes.py is the gate in front of the signed release, and release.yml runs on v* tags
# alone, so no pull request would otherwise run it: its refusals are tested here, in made-up trees.
## Test the refusals of the release check, tools/release-notes.py
test-release:
	@echo "Testing the release check..."
	@python3 tools/test-release-notes.py

## Check that touch is switched only where the watch allows it: never in an onHide (#24)
check-touch:
	@python3 tools/check-touch.py

## Test the device log step of tools/sideload.sh against a made-up watch
test-sideload:
	@echo "Testing the device log step of sideload..."
	@python3 tools/test-sideload.py

# docs/how-it-works.md quotes the code; each quote is marked with the file it comes from (#57).
## Check that every code snippet in docs/how-it-works.md is still in its file, verbatim
check-snippets:
	@python3 tools/check-snippets.py

## Test the snippet check, tools/check-snippets.py, on made-up documents
test-snippets:
	@echo "Testing the snippet check..."
	@python3 tools/test-check-snippets.py

# Every check that needs no SDK, so it runs on a bare clone.
## Run the consistency checks: the manifests, the settings, the explainer's snippets, the tests of the tools, and the help
check: check-manifests check-settings check-touch check-snippets test-sideload test-release test-snippets check-help

## Remove build output
clean:
	@rm -rf Rockits*.prg Rockits*-settings.json test_build* *.debug.xml gen/ internal-mir/ external-mir/ export/ bin/ \
	  lite/resources-stamp premium/resources-stamp dev/resources-stamp
	@echo "Clean complete."

## List the targets and the variables
help:
	@python3 tools/make-help.py Makefile \
	  $(foreach v,$(shell python3 tools/make-help.py Makefile --variables),'$(v)=$(subst ','\'',$($(v)))')
	@test -x "$(SDK_BIN)/monkeyc" || echo "No Connect IQ SDK at SDK_BIN: the targets that run the SDK locally need one."

## Check that every target and variable has help
check-help:
	@echo "Checking the help..."
	@python3 tools/make-help.py Makefile --check
