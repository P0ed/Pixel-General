### Build

```
xcodebuild build -scheme PG -configuration Release -destination 'platform=macOS'
```

### Build and install

```sh
xcodebuild -project PG.xcodeproj -scheme PG -configuration Release -destination 'platform=macOS,variant=Mac Catalyst' -derivedDataPath /tmp/PGRelease -archivePath /tmp/PGRelease.xcarchive CODE_SIGNING_ALLOWED=NO archive && ditto /tmp/PGRelease.xcarchive/Products/Applications/PG.app /Applications/PG.app
```

### Test

```
swift test --package-path COR
```

### Render units

Render every unit shape in both facings to a labeled PNG:
```sh
swift run --package-path GFX GFXUnitSheet /tmp/units.png && open /tmp/units.png
```

### Rules

- Do not write migration code for data structures unless asked
- Do not write comments unless describing something sketchy
