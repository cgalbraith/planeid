.PHONY: generate test build-for-testing

SIMULATOR_ID ?= $(shell xcrun simctl list devices available -j | python3 -c 'import json,sys; d=json.load(sys.stdin); print(next(x["udid"] for v in d["devices"].values() for x in v if x.get("isAvailable") and "iPhone" in x["name"]))')

generate:
	python3 generate_pbxproj.py

build-for-testing:
	xcodebuild build-for-testing -project PlaneID.xcodeproj -scheme PlaneID \
		-destination 'platform=iOS Simulator,id=$(SIMULATOR_ID)' -quiet

test:
	xcodebuild test -project PlaneID.xcodeproj -scheme PlaneID \
		-destination 'platform=iOS Simulator,id=$(SIMULATOR_ID)' $(TEST_ARGS) -quiet
