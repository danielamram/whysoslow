.PHONY: test probe app release

test:
	swift test

probe:
	swift run whysoslow-probe

app:
	cd App && xcodegen generate && xcodebuild -project WhySoSlow.xcodeproj -scheme WhySoSlow -configuration Release -destination "generic/platform=macOS" -derivedDataPath build build

release:
	./scripts/release.sh
