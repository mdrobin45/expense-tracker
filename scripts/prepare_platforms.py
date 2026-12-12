#!/usr/bin/env python3
"""Make sure the generated platform folders exist and android/ is ready to sign.

1. Generate whichever of android/ and ios/ is missing with `flutter create`
   (uses the Flutter version installed on the build machine, so the Gradle
   files always match it).
2. Add the INTERNET permission (google_fonts downloads Inter at runtime).
3. Set the app label to "Expense Tracker".
4. Sign release builds with the Codemagic keystore (CM_KEYSTORE_* variables),
   falling back to the debug key when those aren't set (e.g. local builds).

ios/ is generated even though CI only builds the APK: `flutter_launcher_icons`
writes the iOS appiconset straight to disk without creating the directory
first, so a missing ios/ fails the icon step with a PathNotFoundException.

Safe to run more than once: each step is skipped if it was already done.
Once the platform folders are committed to the repo, step 1 no longer runs.
"""
import os
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
ANDROID = ROOT / "android"
IOS = ROOT / "ios"
ORG = os.environ.get("ANDROID_ORG", "com.example")

# Marker each `flutter create` leaves behind, used to tell a generated platform
# folder from an empty one.
PLATFORMS = {"android": ANDROID / "app", "ios": IOS / "Runner"}


def fail(msg: str) -> None:
    print(f"prepare_platforms: {msg}", file=sys.stderr)
    sys.exit(1)


def generate() -> None:
    missing = [name for name, marker in PLATFORMS.items() if not marker.is_dir()]
    if not missing:
        print("android/ and ios/ already exist, not regenerating")
        return
    print(f"Generating {', '.join(f'{p}/' for p in missing)} with flutter create (org {ORG})")
    subprocess.run(
        [
            "flutter", "create", ".",
            f"--platforms={','.join(missing)}",
            "--project-name", "expense_tracker",
            "--org", ORG,
        ],
        cwd=ROOT,
        check=True,
    )
    still_missing = [name for name in missing if not PLATFORMS[name].is_dir()]
    if still_missing:
        fail(f"flutter create did not produce: {', '.join(still_missing)}")


def patch_manifest() -> None:
    manifest = ANDROID / "app/src/main/AndroidManifest.xml"
    if not manifest.exists():
        fail(f"{manifest} not found")
    text = manifest.read_text()
    if "android.permission.INTERNET" not in text:
        text = text.replace(
            "<application",
            '<uses-permission android:name="android.permission.INTERNET"/>\n'
            "    <application",
            1,
        )
    text = re.sub(
        r'android:label="[^"]*"', 'android:label="Expense Tracker"', text, count=1
    )
    manifest.write_text(text)


KTS_SIGNING = """
    signingConfigs {
        create("release") {
            val keystorePath = System.getenv("CM_KEYSTORE_PATH")
            if (keystorePath != null) {
                storeFile = file(keystorePath)
                storePassword = System.getenv("CM_KEYSTORE_PASSWORD")
                keyAlias = System.getenv("CM_KEY_ALIAS")
                keyPassword = System.getenv("CM_KEY_PASSWORD")
            }
        }
    }
"""

GROOVY_SIGNING = """
    signingConfigs {
        release {
            if (System.getenv("CM_KEYSTORE_PATH")) {
                storeFile file(System.getenv("CM_KEYSTORE_PATH"))
                storePassword System.getenv("CM_KEYSTORE_PASSWORD")
                keyAlias System.getenv("CM_KEY_ALIAS")
                keyPassword System.getenv("CM_KEY_PASSWORD")
            }
        }
    }
"""


def patch_gradle() -> None:
    kts = ANDROID / "app/build.gradle.kts"
    groovy = ANDROID / "app/build.gradle"
    if kts.exists():
        path, block = kts, KTS_SIGNING
        debug_line = re.compile(r'signingConfig\s*=\s*signingConfigs\.getByName\("debug"\)')
        new_line = (
            'signingConfig = if (System.getenv("CM_KEYSTORE_PATH") != null) '
            'signingConfigs.getByName("release") else signingConfigs.getByName("debug")'
        )
    elif groovy.exists():
        path, block = groovy, GROOVY_SIGNING
        debug_line = re.compile(r"signingConfig\s*=?\s*signingConfigs\.debug")
        new_line = (
            'signingConfig System.getenv("CM_KEYSTORE_PATH") '
            "? signingConfigs.release : signingConfigs.debug"
        )
    else:
        fail("neither android/app/build.gradle.kts nor build.gradle exists")

    text = path.read_text()
    if "CM_KEYSTORE_PATH" in text:
        print(f"{path.name} already set up for release signing")
        return
    text, n = re.subn(r"\n(\s*)buildTypes\s*\{", lambda m: block + m.group(0), text, count=1)
    if n != 1:
        fail(f"could not find buildTypes in {path.name}")
    text, n = debug_line.subn(new_line, text, count=1)
    if n != 1:
        fail(f"could not find the debug signingConfig line in {path.name}")
    path.write_text(text)
    print(f"Patched {path.name} for release signing")


if __name__ == "__main__":
    generate()
    patch_manifest()
    patch_gradle()
    print("android/ and ios/ are ready")
