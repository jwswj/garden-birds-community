# Contributing

The tests use fabricated examples and in-memory media. Do not connect public CI to a home network. Use a fresh simulator with no saved connection. Keep signing and personal deployment files outside Git.

## Viewer

Install Go 1.26 or newer and FFmpeg. Run these checks in `bridge/`.

```sh
go vet ./...
go test -race ./...
```

The tests cover key checks, blocked routes, request and response filtering, redirects, file conversion and generic errors. Run a Compose smoke test with disposable volumes before updating the upstream digest.

## iPhone and iPad

The generated project is checked in. From `apps/ios/`, use `xcodegen generate` after editing the project specification or adding files. The original artwork is built with `swift Tools/DrawWren.swift`.

Choose an installed simulator and run the test suite from Xcode, or run this command.

```sh
xcodebuild -project GardenBirds.xcodeproj -scheme GardenBirds \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  -parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO test
```

Check both size classes, long bird names, rotation, silent opening, quiz replay, missed calls and the ability to forget the connection. Never submit a real clip, camera label, address, screenshot of a configured system or signing identifier. Follow the [publication checks](SECURITY.md).
