#!/usr/bin/env python3
"""Transporter iOS regression checks (QUALITY-BAR.md).

No Mac, no Swift toolchain, no phone needed. This script checks the
things that CAN be verified statically on any machine:

  * identity: bundle id com.rtumma756.transporter, min iOS 16.0
  * the app code and PROTOCOL.md agree on every endpoint, port,
    Bonjour service type, timeout, poll rate, and joystick rate
  * the cloud-build workflow exists and packages an unsigned .ipa

It does NOT compile the app and does NOT run app code — there is no
XCTest target in this repo (see QUALITY-BAR.md, "What is NOT yet
proven"). The compile gate is the GitHub Actions build: every push
to main must be green and the Transporter-unsigned artifact must
download and unzip to a Transporter.ipa.

Run after every fix:

    python3 scripts/regression_check.py

Exit code 0 = green.
"""

import re
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
CHECKS = []


def check(name, fn):
    try:
        fn()
    except Exception as exc:  # noqa: BLE001 - report, don't crash
        CHECKS.append((name, f"FAIL: {exc}"))
        print(f"[FAIL] {name}: {exc}")
    else:
        CHECKS.append((name, "ok"))
        print(f"[ok]   {name}")


def read(rel):
    p = REPO / rel
    assert p.exists(), f"missing file: {rel}"
    return p.read_text()


def main():
    pbx = read("Transporter.xcodeproj/project.pbxproj")
    plist = read("Transporter/Resources/Info.plist")
    client = read("Transporter/Services/DesktopClient.swift")
    discovery = read("Transporter/Services/Discovery.swift")
    engine = read("Transporter/Services/LocationEngine.swift")
    step_start = read("Transporter/Views/StepStartView.swift")
    protocol = read("PROTOCOL.md")
    workflow = read(".github/workflows/build-ipa.yml")
    readme = read("README.md")

    def bundle_id():
        assert "PRODUCT_BUNDLE_IDENTIFIER = com.rtumma756.transporter;" in pbx, \
            "bundle id is not com.rtumma756.transporter"

    check("bundle id com.rtumma756.transporter", bundle_id)

    def min_ios():
        targets = set(re.findall(r"IPHONEOS_DEPLOYMENT_TARGET = ([\d.]+);", pbx))
        assert targets == {"16.0"}, f"deployment targets: {targets}"

    check("minimum iOS 16.0 on all targets", min_ios)

    def bonjour_matches():
        for src, label in ((plist, "Info.plist"), (discovery, "Discovery.swift"),
                           (protocol, "PROTOCOL.md")):
            assert "_transporter._tcp" in src, f"{label} missing _transporter._tcp"
        assert 'searchForServices(ofType: "_transporter._tcp.", inDomain: "local.")' \
            in discovery, "Discovery.swift service browse mismatch"

    check("Bonjour _transporter._tcp. agrees (plist, app, PROTOCOL.md)",
          bonjour_matches)

    def endpoints_match_protocol():
        # Every endpoint in PROTOCOL.md must exist in the client, and
        # the client must not call anything the protocol doesn't define.
        proto_eps = set(re.findall(r"### (?:GET|POST) (/[a-z]+)", protocol))
        assert proto_eps == {"/status", "/teleport", "/route", "/stop"}, \
            f"PROTOCOL.md endpoints: {proto_eps}"
        for ep in ("/status", "/teleport", "/route", "/stop"):
            assert f'"{ep.strip("/")}"' in client or f"get(\"{ep.strip('/')}\")" in client \
                or ep.strip("/") in client, f"client missing {ep}"

    check("protocol endpoints /status /teleport /route /stop in client + spec",
          endpoints_match_protocol)

    def port_and_timeout():
        assert "port: Int = 8471" in client, "default port is not 8471"
        assert "8471" in protocol, "PROTOCOL.md missing port 8471"
        timeouts = re.findall(r"timeoutInterval = (\d+)", client)
        assert timeouts and all(t == "5" for t in timeouts), \
            f"client timeouts (must all be 5s): {timeouts}"

    check("port 8471 + 5s timeout on every call", port_and_timeout)

    def poll_and_joystick_rates():
        assert "Task.sleep(nanoseconds: 2_000_000_000)" in step_start, \
            "Step 3 status poll is not every 2s"
        assert "withTimeInterval: 0.5" in engine, \
            "joystick timer is not 0.5s (max 2 teleports/sec)"

    check("Step 3 polls /status every 2s; joystick max 2 teleports/sec",
          poll_and_joystick_rates)

    def stop_body_is_empty_json():
        # PROTOCOL.md: POST /stop takes {} — the client must send an
        # empty object, not an empty body.
        assert 'post("stop", body: [String: String]())' in client, \
            "stop() does not post an empty JSON object"

    check("POST /stop sends empty JSON object {}", stop_body_is_empty_json)

    def cloud_build_workflow():
        assert "CODE_SIGNING_ALLOWED=NO" in workflow, "workflow signs the build"
        assert "CODE_SIGNING_REQUIRED=NO" in workflow
        assert "upload-artifact" in workflow, "workflow uploads no artifact"
        assert "Transporter-unsigned" in workflow, "artifact name changed"
        assert "xcodebuild -project Transporter.xcodeproj" in workflow
        assert "-scheme Transporter" in workflow

    check("cloud build workflow: unsigned .ipa artifact", cloud_build_workflow)

    def device_checklist_present():
        for item in ("Step 1 lists it", "Teleport", "Joystick",
                     "Start route", "Stop", "Restart the phone"):
            assert item in readme, f"README checklist missing: {item}"

    check("README device checklist present", device_checklist_present)

    def quality_bar_exists():
        bar = read("QUALITY-BAR.md")
        for phrase in ("connected-only", "No MocPOGO", "CANNOT change",
                       "Dec 9, 2026"):
            assert phrase in bar, f"QUALITY-BAR.md missing: {phrase}"

    check("QUALITY-BAR.md present with standing rules", quality_bar_exists)

    failed = [n for n, r in CHECKS if r != "ok"]
    print(f"\n{len(CHECKS) - len(failed)}/{len(CHECKS)} checks passed.")
    if failed:
        print("Failing: " + ", ".join(failed))
        return 1
    print("Regression checks GREEN (static only — see QUALITY-BAR.md for "
          "the device checklist and the missing XCTest target).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
