# Transporter phone ↔ desktop protocol

Version 1. Plain JSON over HTTP on the local network. No auth in v1 — this
runs on your own Wi-Fi only; anyone on that Wi-Fi could drive it, so do not
run it on a network you do not trust. (A pairing PIN is a future hardening,
not v1.)

## Discovery

The desktop advertises itself with Bonjour (mDNS):

- Service type: `_transporter._tcp.`
- Domain: `local.`
- Port: `8471` (default)
- Name: something readable, e.g. the computer's name.

The iOS app browses for `_transporter._tcp.` and shows what it finds. If
Bonjour fails, the user types the desktop's address by hand
(e.g. `192.168.1.10`) and the app uses port `8471`.

## Base

```
http://<desktop-host>:8471/<path>
```

All requests and responses are JSON. Every successful call returns the same
status object. Errors return a non-200 status with `{"error": "<message>"}`.

## Status object (returned by every call)

```json
{
  "status": "ok",
  "app": "Transporter Desktop",
  "version": "1.0.0",
  "simulating": true,
  "current": { "latitude": 43.6426, "longitude": -79.3871 }
}
```

- `status`: always `"ok"` on success.
- `app`: `"Transporter Desktop"`.
- `version`: the desktop's version string.
- `simulating`: `true` while a fake location is active, `false` otherwise.
- `current`: the virtual position while simulating, `null` when not.
  Coordinates are WGS84 decimal degrees.

## Endpoints

### GET /status

Is the desktop there, and what is it doing?

Request: none. Response: the status object (200).

### POST /teleport

Move the virtual position to one point, right now. The joystick uses this:
the phone computes each step locally and posts it about twice a second.

Request:

```json
{ "latitude": 43.6426, "longitude": -79.3871 }
```

Response: the status object (200). `simulating` is `true` and `current` is
the new position. Invalid coordinates → 400 `{"error": "..."}`.

### POST /route

Walk the desktop through a list of points at a speed. The desktop
interpolates between points and advances the virtual position itself.

Request:

```json
{
  "points": [
    { "latitude": 43.6426, "longitude": -79.3871 },
    { "latitude": 43.6532, "longitude": -79.3832 }
  ],
  "speed_mps": 1.4,
  "loop": false
}
```

- `points`: 2 or more. Fewer → 400 `{"error": "..."}`.
- `speed_mps`: metres per second. Walk 1.4, Bike 5.5, Drive 13.9.
- `loop`: `true` repeats the route from the first point when it ends.

Response: the status object (200). `simulating` is `true`. While a route
runs, `GET /status` reports the moving `current`.

### POST /stop

Stop simulating and return the phone to its real location.

Request: `{}` (empty JSON object). Response: the status object (200) with
`simulating: false` and `current: null`. Calling stop when nothing is
simulating is fine — it still returns 200.

## Behaviour the desktop must provide

- `/teleport` applies immediately and holds that position until another
  command, `/stop`, or the phone restarts.
- `/route` replaces any running route or teleport. `/teleport` replaces any
  running route. `/stop` cancels everything.
- While simulating, the phone's reported GPS is the virtual position for
  every app on the phone.
- The desktop must keep its HTTP server on `0.0.0.0:8471` (all interfaces,
  so Wi-Fi clients can reach it) and re-advertise Bonjour if the network
  changes.

## Client rules (this app)

- Timeout 5 seconds per call; on timeout or connection failure the app says
  so in plain words and keeps the last known state.
- The joystick posts at most 2 teleports per second.
- Step 3 polls `GET /status` every 2 seconds while open.

## Versioning

`version` in the status object is informational. If a future version adds
endpoints, it keeps these four working unchanged.
