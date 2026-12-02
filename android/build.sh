#!/usr/bin/env bash
# 새총 서바이벌 2.5D — 안드로이드 APK 빌드 (Gradle 없이 기본 SDK 도구만 사용)
#
#   필요한 것: JDK 11 이상, aapt, dalvik-exchange(dx), zipalign, apksigner, android.jar(API 23 이상)
#     Ubuntu / Debian:  sudo apt install android-sdk-platform-23 aapt dalvik-exchange zipalign apksigner
#     다른 android.jar 를 쓰려면:  ANDROID_JAR=/경로/android.jar ./android/build.sh
#
#   결과: android/build/slingshot-survival.apk
#
#   서명 키
#     기본: android/debug.keystore (없으면 새로 만듦 — 같은 키로 서명해야 폰에서 덮어쓰기 업데이트가 됨)
#     배포용 키:  KEYSTORE=내키.jks KS_PASS=... KEY_ALIAS=... KEY_PASS=... ./android/build.sh
#
#   버전:  VERSION_CODE=6 VERSION_NAME=1.4.1 ./android/build.sh
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
OUT="$HERE/build"
ANDROID_JAR="${ANDROID_JAR:-/usr/lib/android-sdk/platforms/android-23/android.jar}"
DX="${DX:-$(command -v dalvik-exchange || command -v dx || true)}"
KEYSTORE="${KEYSTORE:-$HERE/debug.keystore}"
KS_PASS="${KS_PASS:-android}"
KEY_ALIAS="${KEY_ALIAS:-androiddebugkey}"
KEY_PASS="${KEY_PASS:-android}"
VERSION_CODE="${VERSION_CODE:-5}"
VERSION_NAME="${VERSION_NAME:-1.4.0}"
APK_NAME="slingshot-survival.apk"

need() { command -v "$1" >/dev/null 2>&1 || { echo "필요한 도구가 없습니다: $1" >&2; exit 1; }; }
need java; need javac; need keytool; need aapt; need zipalign; need apksigner
[ -n "$DX" ] || { echo "dx(dalvik-exchange)가 없습니다" >&2; exit 1; }
[ -f "$ANDROID_JAR" ] || { echo "android.jar 가 없습니다: $ANDROID_JAR" >&2; exit 1; }

echo "▶ 1/7 준비"
rm -rf "$OUT"
mkdir -p "$OUT/assets/www" "$OUT/gen" "$OUT/obj"

echo "▶ 2/7 게임 파일 (앱 안에서 인터넷 없이 실행되게)"
# three.js 는 CDN 대신 앱에 넣은 파일로, 구글 글꼴 @import 는 빼고 기기 글꼴 사용
sed -e 's#https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js#three.min.js#' \
    -e '/fonts.googleapis.com/d' \
    "$ROOT/index.html" > "$OUT/assets/www/index.html"
grep -q 'src="three.min.js"' "$OUT/assets/www/index.html" || { echo "index.html 의 three.js 경로를 바꾸지 못했습니다" >&2; exit 1; }
if grep -q 'cdnjs.cloudflare.com\|fonts.googleapis.com' "$OUT/assets/www/index.html"; then
  echo "index.html 에 외부 주소가 남아 있습니다" >&2; exit 1
fi
cp "$HERE/vendor/three-r128.min.js" "$OUT/assets/www/three.min.js"
# Photon 온라인 멀티용 SDK (Photon 을 고를 때만 불러옴)
mkdir -p "$OUT/assets/www/vendor"
cp "$ROOT/vendor/photon-realtime.js" "$OUT/assets/www/vendor/photon-realtime.js"

# 버전 번호를 매니페스트에 넣음
sed -e "s/android:versionCode=\"[0-9]*\"/android:versionCode=\"$VERSION_CODE\"/" \
    -e "s/android:versionName=\"[^\"]*\"/android:versionName=\"$VERSION_NAME\"/" \
    "$HERE/AndroidManifest.xml" > "$OUT/AndroidManifest.xml"

echo "▶ 3/7 리소스 ID (R.java)"
aapt package -f -m -J "$OUT/gen" -M "$OUT/AndroidManifest.xml" -S "$HERE/res" -I "$ANDROID_JAR"

echo "▶ 4/7 자바 컴파일"
javac -nowarn --release 8 -encoding UTF-8 -classpath "$ANDROID_JAR" -d "$OUT/obj" \
  $(find "$HERE/src" "$OUT/gen" -name '*.java') 2>&1 | grep -v '^Picked up\|warning: \[options\]\|^1 warning$\|^[0-9]* warnings$' || true
[ -f "$OUT/obj/com/giru00/slingshot/MainActivity.class" ] || { echo "자바 컴파일 실패" >&2; exit 1; }

echo "▶ 5/7 DEX 변환"
"$DX" --dex --min-sdk-version=24 --output="$OUT/classes.dex" "$OUT/obj" 2>&1 | grep -v '^Picked up' || true
[ -f "$OUT/classes.dex" ] || { echo "dex 변환 실패" >&2; exit 1; }

echo "▶ 6/7 APK 묶기 + 정렬"
# resources.arsc 는 압축하지 않아야 Android 11+ (targetSdk 30+) 에 설치됨
aapt package -f -M "$OUT/AndroidManifest.xml" -S "$HERE/res" -A "$OUT/assets" -I "$ANDROID_JAR" \
  -0 arsc -F "$OUT/app.unaligned.apk"
(cd "$OUT" && aapt add -f app.unaligned.apk classes.dex >/dev/null)
zipalign -f -p 4 "$OUT/app.unaligned.apk" "$OUT/app.aligned.apk"

echo "▶ 7/7 서명"
if [ ! -f "$KEYSTORE" ]; then
  echo "  서명 키가 없어 새로 만듭니다: $KEYSTORE"
  keytool -genkeypair -v -keystore "$KEYSTORE" -storetype JKS -alias "$KEY_ALIAS" \
    -storepass "$KS_PASS" -keypass "$KEY_PASS" -keyalg RSA -keysize 2048 -validity 10000 \
    -dname "CN=Slingshot Survival Debug, O=Slingshot Survival, C=KR" 2>&1 | grep -v '^Picked up' >/dev/null || true
fi
apksigner sign --ks "$KEYSTORE" --ks-pass "pass:$KS_PASS" --ks-key-alias "$KEY_ALIAS" --key-pass "pass:$KEY_PASS" \
  --min-sdk-version 24 --out "$OUT/$APK_NAME" "$OUT/app.aligned.apk" 2>&1 | grep -v '^Picked up' || true
apksigner verify --min-sdk-version 24 "$OUT/$APK_NAME" 2>&1 | grep -v '^Picked up' || true

rm -f "$OUT/app.unaligned.apk" "$OUT/app.aligned.apk"
echo
echo "완료: $OUT/$APK_NAME ($(du -h "$OUT/$APK_NAME" | cut -f1))"
