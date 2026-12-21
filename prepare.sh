#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

flutter create --platforms=android,ios --org com.mashaheerelarabvip --project-name arab_vip "$TMP/arab_vip"

for item in android ios; do
  if [ ! -d "$item" ]; then
    cp -R "$TMP/arab_vip/$item" .
  fi
done

python3 - <<'PY'
from pathlib import Path
import plistlib

p = Path('android/app/src/main/AndroidManifest.xml')
s = p.read_text()

s = s.replace(
    'android:label="arab_vip"',
    'android:label="مشاهير العرب VIP"'
)

for permission in [
    'android.permission.INTERNET',
    'android.permission.RECORD_AUDIO'
]:
    if permission not in s:
        s = s.replace(
            '<application',
            f'<uses-permission android:name="{permission}" />\n    <application',
            1
        )

p.write_text(s)

p = Path('ios/Runner/Info.plist')
d = plistlib.loads(p.read_bytes())

d['CFBundleDisplayName'] = 'مشاهير العرب VIP'
d['NSMicrophoneUsageDescription'] = 'نحتاج إلى إذن الميكروفون لتسجيل الرسائل الصوتية عند اختيارك التسجيل.'

p.write_bytes(plistlib.dumps(d))
PY

flutter pub get
dart run flutter_launcher_icons
flutter analyze --no-fatal-infos --no-fatal-warnings
