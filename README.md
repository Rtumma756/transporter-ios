# Transporter — iPhone companion app

Free, no account, no licence server, no paid dependencies. The iPhone side of
Transporter: it lets you drive **Transporter Desktop** from your phone — map,
teleport, joystick, multi-stop routes, GPX import, saved spots.

## Honest limits — read this first

- **This app CANNOT change the phone's system GPS by itself.** No third-party
  app can. It works only by talking to Transporter Desktop over your Wi-Fi;
  the desktop is the part that applies the location to the phone (through
  Apple's developer location service — the same channel Xcode's Simulate
  Location uses).
- **On mobile data alone it cannot hold a fake location.** Once the phone
  leaves the desktop's Wi-Fi, the desktop can no longer reach it. Holding a
  fake location on cellular data needs MocPOGO's own signed iOS app
  (Native Mode). This app does not do that, and no web page or sideloaded
  app built here can.
- Restarting the phone returns to your real location.
- Some apps can detect simulated locations and may refuse to work while one
  is active.

## How it works

```
iPhone (this app) ── Wi-Fi ──> Transporter Desktop (your computer) ── USB/Wi-Fi ──> iPhone GPS
```

1. **Connect** — the app finds Transporter Desktop on your Wi-Fi (Bonjour,
   or type the computer's address by hand) and checks it is alive.
2. **Pick a place** — map, search, typed coordinates, or long-press to drop a
   pin. Teleport, drive with the joystick (Walk / Bike / Drive), build a
   multi-stop route, or import a GPX file.
3. **Start** — the desktop applies it. Stop returns to your real location.

The phone-to-desktop protocol is plain JSON over HTTP on your local network.
See [PROTOCOL.md](PROTOCOL.md) — the desktop implements the other end.

## Requirements

- iPhone with iOS 16 or later.
- **Developer Mode on** (iOS 16+): Settings → Privacy & Security →
  Developer Mode → on, then restart the phone. The desktop needs this to
  apply locations.
- Transporter Desktop running on a computer on the same Wi-Fi (see
  [Rtumma756/transporter-desktop](https://github.com/Rtumma756/transporter-desktop)).
- A Mac with Xcode to build and install this app (see below).

## Build and install on your iPhone

### Option A — Xcode with your free Apple ID (recommended)

1. On your Mac, install Xcode from the App Store (free).
2. Clone this repo and open `Transporter.xcodeproj`.
3. Plug your iPhone in with a USB cable, unlock it, tap **Trust**.
4. In Xcode, pick your iPhone as the run destination.
5. Xcode → Settings → Accounts → add your Apple ID. Then select the
   **Transporter** target → Signing & Capabilities → Team → your Apple ID.
   (Signing is Automatic. If Xcode complains the bundle ID is taken, change
   `com.rtumma756.transporter` to something unique, e.g.
   `com.yourname.transporter`.)
6. Press Run (▶). The app installs on your phone.
7. On the iPhone: Settings → General → VPN & Device Management → trust your
   Apple ID as a developer. (First install only.)
8. Free Apple ID signing expires after 7 days — the app stops opening until
   you rebuild it from Xcode. A paid Apple Developer account ($99/year)
   signs for a year instead.

### Option B — AltStore / SideStore

1. Install AltStore (or SideStore) on your iPhone and its companion on your
   computer, using your free Apple ID.
2. Build the app once in Xcode (steps 1–5 above) or export an `.ipa`, then
   install it through AltStore. AltStore refreshes the 7-day signing for you
   while your computer is on the same Wi-Fi.

## Using it

1. On your computer, start Transporter Desktop and make sure your iPhone
   trusts it (first time: USB cable, tap Trust, Developer Mode on).
2. On your iPhone, open Transporter. Step 1 should list the desktop —
   tap it, or type the computer's address (e.g. `192.168.1.10`).
3. Step 2: search or long-press the map to pick a spot, then **Teleport
   here**. Or build stops and **Start route**. Or hold the joystick to walk.
4. Step 3 shows what is happening. **Stop** returns to your real location.

## Test checklist (on your Mac + iPhone)

- [ ] Project opens in Xcode with no missing-file errors; every file in
      `Transporter/` appears in the project navigator.
- [ ] Build succeeds (Product → Build) with your Apple ID team selected.
- [ ] App installs and opens on the iPhone (trust the developer first).
- [ ] With Transporter Desktop running on the same Wi-Fi, Step 1 lists it.
- [ ] Teleport to a known place, then open Apple Maps — the blue dot should
      be at the fake place.
- [ ] Joystick: hold up for 10 seconds on Walk — the dot moves ~14 m north.
- [ ] Route: 2 stops, Start route — the dot walks between them.
- [ ] Stop — the dot returns to your real location.
- [ ] Restart the phone — real location, no desktop needed.

## Files

```
Transporter.xcodeproj/          Xcode project
Transporter/
  App/                          App entry (TransporterApp) + 3-step shell
  Models/                       Steps, coordinates, speeds, saved spots, state
  Services/                     Desktop HTTP client, joystick engine,
                                Bonjour discovery, spots, GPX parser
  Views/                        Map, joystick, and the three step screens
  Resources/                    Info.plist (permissions + Bonjour), app icon
PROTOCOL.md                     Phone ↔ desktop messages (for the desktop end)
```

## Privacy

Everything stays on your devices. Saved spots live in UserDefaults on the
phone. The app talks only to Transporter Desktop on your Wi-Fi — no account,
no analytics, nothing uploaded.
