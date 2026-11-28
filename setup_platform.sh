#!/usr/bin/env bash
set -euo pipefail

# vchat 平台工程脚手架 + 一键 release 打包
# 用法：在 vchat 目录下执行 bash setup_platform.sh [android|ios|all]

TARGET="${1:-all}"
ROOT="$(cd "$(dirname "$0")" && pwd)"

echo "==> 1. 在临时目录生成 android/ios 平台工程"
TMP="$(mktemp -d)"
cd "$TMP"
flutter create --project-name vchat --org com.sss2443 --platforms=android,ios .

echo "==> 2. 复制平台目录到工程（保留已有 lib/ 与 pubspec.yaml）"
rm -rf "$ROOT/android" "$ROOT/ios"
cp -R "$TMP/android" "$ROOT/"
cp -R "$TMP/ios" "$ROOT/"
cp "$TMP/.metadata" "$ROOT/.metadata" 2>/dev/null || true
cd "$ROOT"

echo "==> 3. 补 Android 联网权限（release 包必需）"
MANIFEST="android/app/src/main/AndroidManifest.xml"
python3 - "$MANIFEST" <<'PY'
import sys, io
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
if 'android.permission.INTERNET' not in s:
    s = s.replace('<application', '<uses-permission android:name="android.permission.INTERNET"/>\n    <application', 1)
if 'usesCleartextTraffic' not in s:
    s = s.replace('<application', '<application android:usesCleartextTraffic="true"', 1)
io.open(p, 'w', encoding='utf-8').write(s)
print('   manifest patched')
PY

echo "==> 4. 补 iOS 本地网络权限说明"
PLIST="ios/Runner/Info.plist"
python3 - "$PLIST" <<'PY'
import sys, io
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
if 'NSLocalNetworkUsageDescription' not in s:
    add = ('\t<key>NSLocalNetworkUsageDescription</key>\n'
           '\t<string>需要访问本地网络以进行点对点聊天</string>\n')
    s = s.replace('</dict>', add + '</dict>', 1)
io.open(p, 'w', encoding='utf-8').write(s)
print('   info.plist patched')
PY

echo "==> 5. 依赖与打包"
flutter pub get

if [[ "$TARGET" == "android" || "$TARGET" == "all" ]]; then
  flutter build apk --release
  echo "APK: build/app/outputs/flutter-apk/app-release.apk"
fi

if [[ "$TARGET" == "ios" || "$TARGET" == "all" ]]; then
  flutter build ipa --release
  echo "IPA: build/ios/ipa/*.ipa"
fi

echo "完成。release 包为 AOT 编译，安装后无需 JIT。"
