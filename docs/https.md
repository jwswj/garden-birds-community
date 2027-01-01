# Private HTTPS for the viewer

For a device on your LAN, use an existing trusted reverse proxy or install [Caddy](https://caddyserver.com/docs/) on the same host as the viewer. Create an internal DNS record for the chosen viewer name. Set the `GARDEN_LAN_IP` environment variable for the Caddy service to the host's private interface address. Replace the example hostname below with your chosen name. Add this site to your private Caddyfile.

```caddyfile
birds.example.org {
    bind {$GARDEN_LAN_IP}
    tls internal
    reverse_proxy 127.0.0.1:8090
}
```

Check the binding and restrict inbound TCP 443 to trusted devices using the host firewall. Validate the configuration before reloading. Do not configure public DNS or a WAN port forward for this service. Keep the configuration outside the repository.

[Caddy's local issuer](https://caddyserver.com/docs/caddyfile/directives/tls) creates a private certificate authority. Only install a root certificate you control and have verified. A trusted root can issue certificates for other sites too. Transfer only the public root certificate securely from the Caddy data directory, verify its fingerprint independently, and follow [Apple's certificate trust instructions](https://support.apple.com/en-us/102390). Protect the private key on the server. Skip this step when using an already trusted certificate.

Open the viewer address with `/api/v2/health` appended in Safari. Expect HTTP 401 without a key and no certificate warning. Enter the base address and key in Garden Birds. Never put the key into a URL.
