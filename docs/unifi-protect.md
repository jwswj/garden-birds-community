# Use a UniFi Protect camera with Garden Birds

Start with one outdoor camera. By the end of this guide you should be able to play a saved bird call in BirdNET-Go. The last section explains how the iPhone and iPad app fits in.

```text
Protect camera → Protect console or NVR → BirdNET-Go → Garden Birds
                        secure stream       saved clips     photos and quiz
```

**Protect** controls the camera and shares a stream. **UniFi Network** controls routing, firewall rules and optional local DNS. A UniFi gateway alone does not provide a camera stream.

## Before you start

- Use a camera with a microphone, adopted into Protect, and an account authorised to change its settings.
- Have BirdNET-Go running on an always-on computer with persistent storage. This guide assumes its web interface already opens. For installation see [the Compose quick start](../README.md#install-the-viewer). Kubernetes is optional.
- Choose a location where it is appropriate to record sound. A microphone can pick up private conversations and neighbours. Check local requirements and discuss recording with people who may be heard. Leave external audio sharing disabled during setup.
- Keep administrator access private. Use a trusted network and a protected connection when entering stream links. No inbound internet port forwarding, console SSH access or Protect API key is needed for these steps.

## 1. Get a secure stream from Protect

1. In the Protect web app, open **UniFi Devices**, select the camera and check the live picture. Unmute the viewer. Confirm that you can hear outdoor sound and that the camera microphone is enabled. The talk button sends sound to the camera.
2. Open the camera's **Settings**. Look for **Share Livestream → Secure RTSPS Output**. Some versions place the stream quality toggles under **Advanced**. The labels vary by Protect version and camera. See the [UniFi community walkthrough](https://community.ui.com/questions/G6-PTZ-rtsp-stream-not-working/79870c66-d3c7-4f30-81c3-5e339fa7ac0b).
3. Enable the **Low** stream if available. Otherwise use the lowest available quality that carries clear audio. This limits video bandwidth.
4. Copy the generated link beginning with `rtsps://`. Preserve the host, port, path and entire query string. A public viewing link beginning with `https://` serves a different purpose.

**Treat the complete link like a password.** It may grant access to video as well as sound. Paste it only into the private BirdNET-Go stream configuration. Keep it out of Git, support tickets, shell history, screenshots and the iOS app. If exposed, revoke the stream in Protect and verify the old link is unusable before relying on a replacement.

## 2. Check the network path

If BirdNET-Go can reach the Protect console already, proceed to the stream test. A flat home network may need no changes.

For separate VLANs with restricted traffic, open **UniFi Network → Settings** and find the firewall policies or zone matrix. Select the source and destination zones, then create a specific allow rule above the relevant deny rule. Use the console's actual zone, which may be the gateway zone if Protect runs there. Check the [UniFi firewall guide](https://help.ui.com/hc/en-us/articles/115003173168-Zone-Based-Firewalls-in-UniFi) for your version.

| From | To | Allow |
| --- | --- | --- |
| BirdNET-Go server address | Protect console or NVR address in the link | TCP to the link's RTSPS port, normally **7441** |
| Trusted admin device | BirdNET-Go management interface | Only its configured management port |
| Authorised family devices | Protected app endpoint | Only the published app port, commonly HTTPS **443** when configured |

The server initiates the connection to Protect. Use the actual source address seen by the firewall if containers or Kubernetes change it. Allow return traffic for established connections. The phone does not need a route to Protect. Avoid broad access between VLANs. The [UniFi port reference](https://help.ui.com/hc/en-us/articles/218506997-Required-Ports-Reference) distinguishes secure RTSPS on TCP 7441 from plain RTSP on 7447. Keep the secure link.

**Optional local name.** Replace the example name with a name you control. Give the server a stable address. If clients use the UniFi gateway for DNS, create a local **Host (A)** record such as `birds.example.org` pointing to the app endpoint's LAN address. In Network 9.4 the path is **Settings → Policy Table → Create New Policy → DNS**. See [UniFi DNS records](https://help.ui.com/hc/en-us/articles/15179064940439-UniFi-DNS-Records-and-Local-Hostnames) for other versions. Use your own DNS server if clients use that instead. DNS does not add a port or issue a trusted TLS certificate.

## 3. Configure BirdNET-Go

The exact labels depend on the server release. In the BirdNET-Go web interface, set the garden location and time zone, then open **Settings** and find **Audio Streams** or **Audio Stream Configuration**. Choose **Add Stream**.

| Setting | Starting value |
| --- | --- |
| Stream name | A descriptive label such as Garden |
| Stream URL | Paste the entire secure Protect link |
| Type | RTSP with the original `rtsps://` URL |
| Protocol or transport | TCP |
| Media mode | Full stream |
| Audio channel | Start with mono if available. For stereo, compare the two channels and select the clearer one. |
| Model | BirdNET |
| Enabled | On |

**Why full stream?** Some Protect streams fail when a client requests audio alone. Full stream receives video too, so the server must be trusted with that feed. BirdNET-Go uses the sound for detection. Once working, try **Auto** if supported and compare stability.

1. Select **Test Stream**. Confirm an audio track is found. Save the stream and check that its status becomes **Connected**.
2. Find **Clip Settings → Clip Recording** and turn on **Enable Clip Recording**. Choose a supported audio format and a writable clips directory on persistent storage. Start with short clips and set an age or disk-usage limit. Confirm the retention period suits your household.
3. Save and check live audio or the input level in BirdNET-Go. Wait for an actual bird detection. Open that detection and play the saved clip. A successful connection alone does not verify recording.
4. During initial setup, restart the test instance and ensure the stream reconnects and the saved clip still plays. Once one camera works, repeat with a distinct name for each additional outdoor microphone.

## 4. Check Garden Birds

Follow [the phone setup instructions](../README.md#connect-an-iphone-or-ipad) to pair the viewer. The app needs the viewer key and address only. Keep the Protect link exclusively on the server.

On home Wi-Fi, grant **Local Network** access if prompted. Open a bird from the selected date and play a clip. For the sound quiz, wait for at least two different species with playable clips from different minutes, each marked correct or identified with at least 90% confidence. Swipe right on the home screen to try a busier day.

## If something goes wrong

| Symptom | Check first |
| --- | --- |
| No secure stream control | Check camera permissions, model and firmware. Look under both Share Livestream and Advanced. Avoid creating a public link. |
| Stream test times out | Check the route from the server to the NVR, the exact port, rule order and whether the complete link was pasted. |
| Connected but silent | Unmute the viewer, check the actual microphone, try Full stream over TCP and test another quality or channel. |
| Live sound but no playable clip | Look for a detection after enabling recording. Check storage permissions, available space and retention. |
| Browser works but phone fails | Verify Wi-Fi, Local Network permission, host, port, certificate trust and API access. Check the viewer key and make sure you entered the viewer address. |
| Birds appear on the wrong day | Compare the server clock and garden time zone. Set the same time zone on the viewer setup page and the server. |
| Empty quiz | Check for two eligible species and saved files, then try a previous day. |

To disconnect a camera, disable its BirdNET-Go source, turn off the corresponding secure output in Protect if no other client needs it, and remove any dedicated firewall rule. Review previously saved clips and backups separately.
