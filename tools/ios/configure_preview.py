"""Configure the generated Flutter iOS preview project. No network or signing."""
import plistlib
import re
from pathlib import Path

BUNDLE_ID = "com.mashaheerelarabvip.preview"
MIN_IOS = "15.0"
ios = Path("ios")
info = ios / "Runner" / "Info.plist"
with info.open("rb") as source:
    plist = plistlib.load(source)
plist.update({
    "CFBundleDisplayName": "مشاهير العرب VIP",
    "NSCameraUsageDescription": "لاستخدام الكاميرا عند إنشاء صورة أو مكالمة فيديو بموافقتك.",
    "NSMicrophoneUsageDescription": "لتسجيل الصوت والمكالمات عند طلبك وموافقتك.",
    "NSPhotoLibraryUsageDescription": "لاختيار الصور ومقاطع الفيديو التي ترغب بمشاركتها.",
})
with info.open("wb") as output:
    plistlib.dump(plist, output, sort_keys=False)

project = ios / "Runner.xcodeproj" / "project.pbxproj"
text = project.read_text()
def bundle(match):
    current = match.group(2).strip('"')
    if not current.startswith("com.mashaheerelarabvip."):
        raise RuntimeError("Unexpected generated bundle identifier")
    suffix = ".RunnerTests" if current.endswith(".RunnerTests") else ""
    return f"{match.group(1)}{BUNDLE_ID}{suffix};"
text, changed = re.subn(r"(PRODUCT_BUNDLE_IDENTIFIER\s*=\s*)([^;]+);", bundle, text)
if changed < 3:
    raise RuntimeError("Missing expected generated Xcode bundle settings")
text, changed = re.subn(r"(IPHONEOS_DEPLOYMENT_TARGET\s*=\s*)[\d.]+;", rf"\g<1>{MIN_IOS};", text)
if not changed:
    raise RuntimeError("Missing expected iOS deployment target setting")
project.write_text(text)
framework = ios / "Flutter" / "AppFrameworkInfo.plist"
if framework.exists():
    with framework.open("rb") as source:
        data = plistlib.load(source)
    data["MinimumOSVersion"] = MIN_IOS
    with framework.open("wb") as output:
        plistlib.dump(data, output, sort_keys=False)
podfile = ios / "Podfile"
if podfile.exists():
    data = podfile.read_text()
    data, changed = re.subn(r"(?m)^\s*#?\s*platform\s+:ios,\s*['\"][^'\"]+['\"]\s*$", f"platform :ios, '{MIN_IOS}'", data, count=1)
    if not changed:
        data = f"platform :ios, '{MIN_IOS}'\n" + data
    podfile.write_text(data)
else:
    podfile.write_text(Path("tools/ios/Podfile.preview").read_text())
print("Configured provisional iOS bundle ID and permission descriptions; no signing or service access.")
