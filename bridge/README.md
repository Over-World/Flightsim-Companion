# Flightsim Companion Bridge

Desktop app (Linux, Windows, macOS) that connects the Flightsim Companion
tablet app to the flight simulator on this PC. It runs in the tray.

- Talks to X-Plane 12's web API on this PC (it only listens on localhost)
  and serves the tablet on the LAN: WebSocket `/v1/live`, procedures at
  `/v1/procedures/{ICAO}` (see `packages/fsc_protocol`).
- Tablets pair once by QR code or six-digit code; each gets its own token,
  removable in the window.
- Advertised via mDNS as `_fsc-bridge._tcp`, port 8090 by default.
- SID/STAR/approaches from X-Plane's CIFP (Custom Data first).

Firewall: allow TCP 8090 from the home network (Windows/macOS ask on first
start; on Linux e.g. `sudo ufw allow from 192.168.0.0/16 to any port 8090 proto tcp`).

```sh
flutter run -d linux        # from this folder
flutter build linux         # build/linux/x64/release/bundle/
flutter test                # core: pairing, server, X-Plane adapter, procedures
```
