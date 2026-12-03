# Transporter iOS quality bar — the good aspects, kept

This file is the permanent record of what is good about the Transporter
iPhone companion app and must never be lost to a new fix. The app drives
Transporter Desktop from the phone over Wi-Fi; the desktop is the part
that applies the location to the phone. The desktop side has its own bar
at `transporter-desktop/QUALITY-BAR.md`. Every item below is covered by
the regression suite (`scripts/regression_check.py` plus the device
checklist), and no fix or update ships unless the suite is green.
Last updated: Dec 3, 2026.

## Standing rules (never drop)

1. **This app CANNOT change the phone's system GPS by itself.** No
   third-party app can. It works only by talking to Transporter
   Desktop over Wi-Fi; the desktop applies the location through
   Apple's developer location service. Never present the app as
   able to spoof on its own.
2. **Connected-only is the rule.** The spoof holds ONLY while the
   phone stays connected to the laptop (USB, or the same Wi-Fi).
   The moment the session drops, iOS reverts to real GPS. (Hold
   test Dec 3, ~2:17 p.m.: "Set & disconnect" did NOT hold — the
   blue dot snapped back <1 min after unplugging.)
3. **No MocPOGO.** The user chose Dec 3, ~2:24 p.m.: "Leave it —
   connected-only is fine." Do NOT re-raise MocPOGO Native Mode
   (~$19.95/mo) or any other paid hold-after-disconnect path.
4. **Free forever.** No account, no licence server, no analytics,
   nothing uploaded. Saved spots live in UserDefaults on the phone.
   The app talks only to Transporter Desktop on the user's Wi-Fi.
5. **On mobile data alone it cannot hold a fake location.** Once the
   phone leaves the desktop's Wi-Fi, the desktop can no longer
   reach it.
6. **Restarting the phone always restores real GPS.**
7. **Press Stop when done.** Stop returns the phone to its real
   location. Remind him every time: press Stop when finished.
8. **Some apps can detect simulated locations** and may refuse to
   work while one is active. Undetectability is never promised.

## Proven good

1. **Installed and opening on his phone, Dec 3, ~1:18 p.m.**
   Installed via Sideloadly v0.80 over USB. iPhone: "Rakesh's
   iPhone", iOS 27.2.1, UDID `00008150-000C11E60299401C`. Free
   Apple ID signing (team `82ZA353G88`, Apple ID
   `narayanashetty.work@gmail.com`). Developer Mode ON (confirmed
   Dec 3, 1:52 p.m.).
2. **Cloud build green, Dec 2, 9:37 p.m. (run #4).** GitHub Actions
   builds an unsigned `.ipa` on a macOS runner — no Mac needed.
   The artifact `Transporter-unsigned` was verified as a real valid
   `.ipa` (193K, bundle `com.rtumma756.transporter`, min iOS 16.0);
   a copy is at `~/workspace/Transporter-unsigned.ipa`. Unsigned —
   installs from Windows via Sideloadly/AltStore with his free
   Apple ID (7-day signing).
3. **3-step flow** — Step 1 Connect (Bonjour discovery, or type the
   desktop's address by hand), Step 2 Pick (map, search, typed
   coordinates, long-press to drop a pin), Step 3 Start & Stop.
   Map, teleport, joystick (Walk / Bike / Drive), multi-stop
   routes, GPX import, saved spots.
4. **Protocol matches the desktop, exactly.** Plain JSON over HTTP
   on port 8471: `GET /status`, `POST /teleport`, `POST /route`,
   `POST /stop`. Spec in `PROTOCOL.md`; the client
   (`Services/DesktopClient.swift`) implements the same four calls
   with a 5-second timeout per call, plain-words errors, and keeps
   the last known state on failure. Step 3 polls `GET /status`
   every 2 seconds while open. The joystick posts at most 2
   teleports per second. `scripts/regression_check.py` checks the
   app code and the protocol spec agree on every endpoint, port,
   service type, and timeout.
5. **Bonjour discovery** — the app browses for `_transporter._tcp`
   on `local.`; if Bonjour fails, the address can be typed by hand.
   (Desktop advertises the same service type on port 8471.)
6. **iOS 16+.** Bundle `com.rtumma756.transporter`, minimum iOS
   16.0, version 1.0. Developer Mode on is required (iOS 16+).
7. **Free Apple ID signing lasts 7 days** — after that the app stops
   opening until reinstalled the same way. A paid Apple Developer
   account ($99/year) would sign for a year instead. (His install
   expires ~Dec 9, 2026 — re-sign via Sideloadly around then.)

## What is NOT yet proven (do not claim it)

- **No in-app live test has been run yet.** The Dec 3 spoof proof
  (blue dot at Deverell St, Whitby/Oshawa) was driven from the
  desktop web UI, not from the iPhone app. Teleport, joystick,
  route, and Stop from the app itself are still untested on his
  phone — see the device checklist below.
- **No unit-test target exists in this repo.** There is no XCTest
  target and no test file; the "97/97 tests pass" figure in the
  family history belongs to Transporter Desktop, not this app.
  The automated checks here are static consistency checks plus
  the cloud build — they do not execute app code. Adding a real
  XCTest target needs a Mac (or a workflow job that runs
  `xcodebuild test`); that is an open gap, not a covered item.
- **NOT compiled locally** — no Swift toolchain in this
  environment. The only compile proof is the GitHub Actions build.

## Process rule (user, Dec 3)

New fixes must never compromise the basics. Regression test cases run
after EACH fix or any update to hold the good aspects above. The suite
is the gate: no ship without green.

## Regression suite

- **Automated checks (no phone, no Mac needed):**
  `python3 scripts/regression_check.py` — verifies the bundle ID
  (`com.rtumma756.transporter`), minimum iOS 16.0, Bonjour service
  type (`_transporter._tcp.`) in the app, `Info.plist`, and
  `PROTOCOL.md`, the four protocol endpoints + port 8471 + 5-second
  timeout in `DesktopClient.swift`, the 2-second status poll and
  joystick rate in the app code, and that the cloud-build workflow
  exists and packages an unsigned `.ipa`. Run it after every fix.
- **Cloud build (the compile gate):** every push to `main` runs
  GitHub Actions (`build-ipa.yml`) — the build must be green and
  the `Transporter-unsigned` artifact must download and unzip to
  a `Transporter.ipa`. No fix ships without a green run.
- **Device checklist (needs his iPhone + laptop — never claimed
  verified without it):** the test checklist in the README, run
  with Transporter Desktop running on the same Wi-Fi:
  1. Latest Actions run green; artifact downloads and unzips to a
     `Transporter.ipa`. [DONE Dec 2, run #4]
  2. App installs via Sideloadly (trust the developer first) and
     opens. [DONE Dec 3, ~1:18 p.m.]
  3. Step 1 lists the desktop on the same Wi-Fi. [NOT YET TESTED]
  4. Teleport to a known place, then open Apple Maps — the blue dot
     should be at the fake place. [NOT YET TESTED from the app;
     proven from the desktop web UI Dec 3, ~2:14 p.m.]
  5. Joystick: hold up for 10 seconds on Walk — the dot moves
     ~14 m north. [NOT YET TESTED]
  6. Route: 2 stops, Start route — the dot walks between them.
     [NOT YET TESTED]
  7. Stop — the dot returns to real location. [NOT YET TESTED]
  8. Restart the phone — real location, no desktop needed.
     [NOT YET TESTED]

## Open items

- **Re-sign ~Dec 9, 2026.** The free-Apple-ID signing from the
  Dec 3 install expires around then; reinstall the latest
  `.ipa` via Sideloadly (or AltStore, which refreshes it
  automatically while the PC is on the same Wi-Fi).
- **No XCTest target yet** (see above) — the honest gap in this
  repo's suite.
- The desktop-side 12-step test and the in-app checklist above
  still need his live run; until then, "works from the app" is
  unproven.
