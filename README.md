<p align="center"><img src="apps/ios/GardenBirds/Assets.xcassets/Wren.imageset/Wren.png" width="112" alt="Blue wren"></p>

# Garden Birds

Turn garden recordings into a daily bird guide and a listening game for iPhone and iPad. Browse the busiest visitors, swipe back a day, hear names and field notes, then try identifying a bird from its call. Each quiz uses up to five species. Replay and compare calls, then practise the ones you missed.

The app has an English field guide for 44 Australian species and a fallback for other birds. The [field guide references](apps/ios/FieldGuideSources.md) explain the coverage. Detections are automatic and can be wrong.

**[Set up UniFi Protect](docs/unifi-protect.md)** · **[Privacy and access](SECURITY.md)** · **[Build and test](CONTRIBUTING.md)**

```text
Outdoor microphone or Protect camera
                 ↓
BirdNET-Go  →  Garden Birds viewer  →  iPhone or iPad
   private        read-only API           HTTPS
```

[BirdNET-Go](https://github.com/tphakala/birdnet-go) handles detection and storage as a separate application. This repository contains the native [SwiftUI app](apps/ios), a small [Go service](bridge) that filters the API, and an optional Compose profile that downloads a pinned upstream image. No cluster or UniFi hardware is required if you already have a suitable source.

## Explore without hardware

Open [GardenBirds.xcodeproj](apps/ios/GardenBirds.xcodeproj) in Xcode on a Mac, choose an iPhone or iPad simulator, and press Run. Tap **Explore a sample garden**. The four example birds let you browse the guide offline. Connect a server for photos, recordings and the sound quiz.

## Install the viewer

Use an always-on host with a current Docker Engine (28 or later), Docker Compose with environment-backed secrets, and OpenSSL. The examples use a POSIX shell. The ports start on the host's loopback interface. See [Docker port publishing](https://docs.docker.com/engine/network/port-publishing/) and [Compose secrets](https://docs.docker.com/compose/how-tos/use-secrets/).

```sh
git clone https://github.com/jwswj/garden-birds-community.git
cd garden-birds-community
./scripts/setup.sh
```

The script creates a private settings file outside the checkout. Edit it in a local editor and keep a copy of the viewer key in your password manager. Choose one installation below.

### New BirdNET-Go installation

1. Set `GARDEN_TZ` in the settings file to your garden's IANA time zone. Leave `BIRDNET_ORIGIN` unset.
2. Run the following from the repository root.

```sh
docker compose --env-file "$HOME/.config/garden-birds/viewer.env" --profile local up -d --build
```

3. Open [BirdNET-Go on the server](http://127.0.0.1:8080/). On a headless host, use a trusted admin tunnel to that loopback port. Configure your garden location, audio input and clip recording. For a Protect camera, follow the [UniFi guide](docs/unifi-protect.md).
4. Confirm a saved clip plays in BirdNET-Go. A new installation has no historical recordings.

The local profile seeds an empty settings volume with weather lookups, BirdWeather uploads and Sentry disabled. It preserves existing settings. Recordings and configuration live in Docker volumes. Back up both securely before upgrades. Never remove volumes when updating a live installation.

### Existing BirdNET-Go installation

Add `BIRDNET_ORIGIN=https://detector.example.org` to the settings file using an origin reachable **from the viewer container**. Omit paths, credentials and query strings. Prefer HTTPS across networks. A loopback address inside the container points to the container itself.

```sh
docker compose --env-file "$HOME/.config/garden-birds/viewer.env" up -d --build
```

The viewer needs read access to the v2 health, species analytics, detections, audio, species images and image credits routes. Upstream interactive sign-in is unsupported. Keep existing authentication in place. If those reads are unavailable, provide a restricted service route or use an isolated local installation.

## Connect an iPhone or iPad

1. Put a private HTTPS reverse proxy on the viewer host. Forward only the viewer port, `127.0.0.1:8090`. Keep management port 8080 private. Limit access to trusted devices over your LAN or VPN. Disable request logging for the viewer. Do not open internet ports.
2. Give it a DNS name and a certificate trusted by your devices. A [Caddy example](docs/https.md) covers a private network. The simulator on the same Mac as the viewer can also use `http://127.0.0.1:8090`.
3. Open the Xcode project, select the app target, choose your own signing team and unique bundle identifier, then run on a device with iOS or iPadOS 17 or newer. The source distribution does not include a signed app.
4. Enter the **viewer** HTTPS address and the key from the settings file. Choose the garden time zone. Allow Local Network access if prompted and tap **Test and connect**. Leave extra photos off to avoid direct iNaturalist requests from the app.
5. Tap a bird to explore it. Tap **Sound quiz** or **Quiz** to play. The quiz needs two species with playable calls from different minutes, each verified correct or at least 90% confidence. On a quiet day, swipe right for an earlier date.

Use the gear button to change or forget a connection. Enter the viewer key again when changing settings. A viewer key grants access to **all available recordings**, including incidental speech. Review [the access model](SECURITY.md) before distributing it.

## Licence

The original Garden Birds code, text and illustrations here are [MIT licensed](LICENSE). BirdNET-Go, its models, the container dependencies, recordings and remotely served photos retain their own terms. Review the [upstream noncommercial licence](https://github.com/tphakala/birdnet-go/blob/main/LICENSE) and [model terms](https://github.com/birdnet-team/BirdNET-Analyzer#license) before deployment or redistribution. This is an independent client.
