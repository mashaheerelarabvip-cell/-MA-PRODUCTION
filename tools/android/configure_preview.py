"""Configure a freshly generated Flutter Android scaffold for preview only."""
from pathlib import Path
import re
import xml.etree.ElementTree as ET

PACKAGE = "com.mashaheerelarabvip.preview"
MIN_SDK = 24
ANDROID_URI = "http://schemas.android.com/apk/res/android"
ET.register_namespace("android", ANDROID_URI)
android = "{" + ANDROID_URI + "}"

app = Path("android/app")
gradle = app / "build.gradle.kts"
if not gradle.exists():
    gradle = app / "build.gradle"
data = gradle.read_text()
data, changes = re.subn(
    r'(\bapplicationId\s*(?:=\s*|\s+))["\']com\.mashaheerelarabvip\.[\w.]+["\']',
    lambda m: m.group(1) + '"' + PACKAGE + '"', data, count=1)
if changes != 1:
    raise RuntimeError("Expected generated application ID not found")
data, changes = re.subn(
    r'(\bminSdk(?:Version)?\s*(?:=\s*|\s+))(?:flutter\.minSdkVersion|\d+)',
    lambda m: m.group(1) + str(MIN_SDK), data, count=1)
if changes != 1:
    raise RuntimeError("Expected generated minimum SDK setting not found")
# Flutter's generated release build uses the disposable debug signing key.
# Require that behavior instead of introducing a production signing mechanism.
if not (re.search(r'signingConfig\s*=\s*signingConfigs\.getByName\(["\']debug["\']\)', data)
        or re.search(r'signingConfig\s+signingConfigs\.debug\b', data)):
    raise RuntimeError("Expected scaffold preview signing setting not found")
gradle.write_text(data)

manifest = app / "src/main/AndroidManifest.xml"
tree = ET.parse(manifest)
root = tree.getroot()
application = root.find("application")
if application is None:
    raise RuntimeError("Missing application element")
application.set(android + "label", "مشاهير العرب VIP")
permissions = ["INTERNET", "CAMERA", "RECORD_AUDIO", "MODIFY_AUDIO_SETTINGS"]
existing = {p.get(android + "name") for p in root.findall("uses-permission")}
for permission in permissions:
    name = "android.permission." + permission
    if name not in existing:
        root.insert(0, ET.Element("uses-permission", {android + "name": name}))
# Do not make cameras or microphones mandatory for installing the preview.
for feature in ("android.hardware.camera", "android.hardware.microphone"):
    if not any(x.get(android + "name") == feature for x in root.findall("uses-feature")):
        root.insert(0, ET.Element("uses-feature", {
            android + "name": feature, android + "required": "false"}))
tree.write(manifest, encoding="utf-8", xml_declaration=True)
print("Prepared the provisional Android package, label, permissions and preview signing.")
