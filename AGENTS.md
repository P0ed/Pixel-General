### Targets

- `PG` (Pixel General) uses `COR` and `PG/Assets.xcassets`.
- `PE` (Pixel Emblem) uses `CORE` and `PE/Assets.xcassets`.

Both apps share `GFX` and `SFX`. Each catalog has its own `AppIcon`. Only PG includes the `Flags` group.

### Build

```sh
xcodebuild build -scheme PG -configuration Release -destination 'platform=macOS,variant=Mac Catalyst'
xcodebuild build -scheme PE -configuration Release -destination 'platform=macOS,variant=Mac Catalyst'
```

### Build and install

PG

```sh
xcodebuild -project PG.xcodeproj -scheme PG -configuration Release -destination 'platform=macOS,variant=Mac Catalyst' -derivedDataPath /tmp/PGRelease -archivePath /tmp/PGRelease.xcarchive CODE_SIGNING_ALLOWED=NO archive && ditto /tmp/PGRelease.xcarchive/Products/Applications/PG.app /Applications/PG.app
```

PE

```sh
xcodebuild -project PG.xcodeproj -scheme PE -configuration Release -destination 'platform=macOS,variant=Mac Catalyst' -derivedDataPath /tmp/PERelease -archivePath /tmp/PERelease.xcarchive CODE_SIGNING_ALLOWED=NO archive && ditto /tmp/PERelease.xcarchive/Products/Applications/PE.app /Applications/PE.app
```

### Test

PG

```sh
swift test --package-path COR
xcodebuild -project PG.xcodeproj -scheme CORTests -destination 'platform=macOS' test
```

PE

```sh
swift test --package-path CORE
xcodebuild -project PG.xcodeproj -scheme PE -destination 'platform=macOS,variant=Mac Catalyst' CODE_SIGNING_ALLOWED=NO test
```

### Render units

Render PG units in both facings.

```sh
swift run --package-path GFX GFXUnitSheet /tmp/units.png && open /tmp/units.png
```

Render PE units in all four facings.

```sh
swift run --package-path GFX GFXUnitSheet /tmp/pe-units.png --fantasy && open /tmp/pe-units.png
```

### Rules

- Do not write migration code for data structures unless asked
- Do not write comments unless describing something sketchy
