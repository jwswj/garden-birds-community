# Privacy and security

Keep camera links, network details, recordings, account identifiers and support logs out of public issues and commits. Report vulnerabilities through the repository's private security reporting feature. Reproduce problems with invented data.

## What a viewer can see

The app uses a shared bearer key over HTTPS. It can read daily species counts, times, review status, confidence, species images and credits, and **all detection recordings by ID**. There is no per-camera access control. Use a separate detector instance for sources that should never be shared with viewers. Keep indoor microphones and sensitive conversations out of recordings. Choose a short retention period.

The Go service accepts a limited set of GET requests, constructs its own upstream queries, and returns selected fields. It discards upstream headers, source links, clip paths and error bodies. It re-encodes supported images as JPEG and audio as mono WAV (up to 60 seconds). This removes file metadata but preserves the audible content. The viewer cannot change settings. The server operator, the host and any TLS terminator must be trusted.

The app keeps the connection in a device-only Keychain item. It keeps app-level sighting, photo and recording caches in memory. The time zone is a local preference. iNaturalist is opt-in on the client. The detector may independently contact image providers or configured integrations. Review its privacy settings and restrict outbound traffic if needed. Neither the app nor the viewer is designed for exposure to the public internet.

## Losing access or a device

**Forget this garden** removes the local connection. To revoke the shared key everywhere, generate a new value with `openssl rand -hex 32` in a private terminal, update the settings file and recreate the viewer using your original Compose command with `--force-recreate viewer`. Check the old key fails. Reconnect trusted devices. Revoke any separately exposed camera links at the recorder.

## Before publishing a change

Run `python3 scripts/privacy.py` on staged changes and `python3 scripts/privacy.py --history` before publication. Run a secret scanner such as Gitleaks as well. Review file names, metadata and diffs manually. Pattern checks cannot detect every private value. Use a clean export if private history entered a development branch. Rotate exposed credentials immediately.
