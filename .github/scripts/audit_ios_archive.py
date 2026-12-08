#!/usr/bin/env python3
"""Fail before TestFlight upload if the release archive lost key app metadata."""
import argparse
import plistlib
import subprocess
from pathlib import Path

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("archive", type=Path)
parser.add_argument("bundle_id")
parser.add_argument("build")
parser.add_argument("marketing_version")
args = parser.parse_args()

apps = list((args.archive / "Products/Applications").glob("*.app"))
if len(apps) != 1:
    raise SystemExit(f"Expected one archived app, found {len(apps)}")
app = apps[0]


def require(condition, message):
    if not condition:
        raise SystemExit(message)


def read_plist(path):
    with path.open("rb") as source:
        return plistlib.load(source)


info = read_plist(app / "Info.plist")
require(info.get("CFBundleIdentifier") == args.bundle_id, "Wrong bundle in iOS archive")
require(str(info.get("CFBundleVersion")) == args.build, "Run and archived build numbers differ")
require(info.get("CFBundleShortVersionString") == args.marketing_version,
        "Export preset and archived marketing versions differ")
require(info.get("UIDeviceFamily") == [1], "iOS release must target iPhone only")
require("iPhoneOS" in info.get("CFBundleSupportedPlatforms", []), "Archive must target physical iPhone")
require(info.get("MinimumOSVersion"), "Archive did not specify a deployment target")
require(info.get("UILaunchStoryboardName") or info.get("UILaunchScreen"),
        "Archive is missing the iOS launch screen")
orientations = info.get("UISupportedInterfaceOrientations", [])
require(orientations == ["UIInterfaceOrientationPortrait"], f"Unexpected iPhone orientations: {orientations}")
manifest = read_plist(app / "PrivacyInfo.xcprivacy")
require(manifest.get("NSPrivacyTracking") is False, "Expected no app tracking")
require(isinstance(manifest.get("NSPrivacyAccessedAPITypes"), list), "Required-reason declarations missing")
result = subprocess.run(["codesign", "--display", "--entitlements", "-", "--xml", str(app)],
                        check=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
require(bool(result.stdout.strip()), "Archive did not expose signed entitlements")
entitlements = plistlib.loads(result.stdout)
require(isinstance(entitlements, dict), "Signed entitlements are not a dictionary")
require(not entitlements.get("get-task-allow", False), "Archive includes debugger entitlement")
print(f"Checked {args.bundle_id} version {args.marketing_version} build {args.build}: iPhone-only portrait, launch screen, release entitlement, and privacy manifest.")
