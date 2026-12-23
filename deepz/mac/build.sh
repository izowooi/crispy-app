#!/bin/bash
# DeepZ 빌드(Apple Silicon) → ~/Applications 에 설치 → 실행
#   ./mac/build.sh              빌드·설치·실행
#   ./mac/build.sh --no-install 빌드만 (mac/build/DeepZ.app)
set -euo pipefail
cd "$(dirname "$0")"

APP="build/DeepZ.app"
INSTALLED="$HOME/Applications/DeepZ.app"
SUPPORT="$HOME/Library/Application Support/DeepZ"
VERSION=$(sed -n 's/^version = "\([^"]*\)"$/\1/p' ../windows/Cargo.toml)
test -n "$VERSION"

rm -rf build
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
# 무료 번역 서버의 서명용 값. 저장소에 넣지 않고 빌드할 때만 읽는다. 없으면 무료 번역이 빠진 앱이 된다.
SECRET="${DEEPZ_APP_SECRET:-$(sed -n 's/^DEEPZ_APP_SECRET=//p' "$HOME/git/.auth/deepz.env" 2>/dev/null | head -1 || true)}"
[ -z "${DEEPZ_NO_SECRET:-}" ] || SECRET=""
MASKED=""
for byte in $(printf '%s' "$SECRET" | od -An -v -tu1); do MASKED="$MASKED$((byte ^ 90)), "; done
printf 'enum AppSecret {\n    static let pad: UInt8 = 90\n    static let masked: [UInt8] = [%s]\n}\n' "$MASKED" > build/AppSecret.swift
[ -n "$SECRET" ] || echo "알림: DEEPZ_APP_SECRET 이 없어 무료 번역 없이 빌드합니다." >&2
swiftc -O -swift-version 5 -target arm64-apple-macos13.0 Sources/main.swift build/AppSecret.swift -o "$APP/Contents/MacOS/DeepZ"
rm build/AppSecret.swift

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleIdentifier</key><string>local.deepz</string>
    <key>CFBundleName</key><string>DeepZ</string>
    <key>CFBundleExecutable</key><string>DeepZ</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>$VERSION</string>
    <key>CFBundleVersion</key><string>$VERSION</string>
    <key>LSMinimumSystemVersion</key><string>13.0</string>
    <key>LSUIElement</key><true/>
</dict>
</plist>
PLIST
# 임시 서명(-)은 빌드마다 다른 앱으로 취급되어 손쉬운 사용 권한이 매번 풀린다. 키체인에 Apple Development 인증서가 있으면
# 그것으로 서명하고, 앱을 "번들 ID + 팀" 으로 알아보게 해 업데이트나 인증서 갱신 뒤에도 권한이 남게 한다.
# 이 서명에는 인증서 주인의 이름이 들어간다. DEEPZ_ADHOC=1 이면 쓰지 않는다.
IDENTITY=""
[ -n "${DEEPZ_ADHOC:-}" ] || IDENTITY=$(security find-identity -v -p codesigning | sed -n 's/.*"\(Apple Development: .*\)"$/\1/p' | head -1)
if [ -n "$IDENTITY" ]; then
    TEAM=$(security find-certificate -c "$IDENTITY" -p | openssl x509 -noout -subject -nameopt multiline | sed -n 's/^ *organizationalUnitName *= *//p')
    test -n "$TEAM"
    codesign --force --timestamp --sign "$IDENTITY" \
        -r "=designated => identifier \"local.deepz\" and anchor apple generic and certificate leaf[subject.OU] = \"$TEAM\"" "$APP"
else
    echo "알림: 임시 서명으로 빌드합니다. 새 버전으로 바꾸면 손쉬운 사용 권한을 다시 켜야 합니다." >&2
    codesign --force --sign - "$APP"
fi
codesign --verify --strict "$APP"

if [ "${1:-}" = "--no-install" ]; then
    echo "빌드 완료: $PWD/$APP"
    exit 0
fi

# API 키는 앱 번들에 넣지 않고, 본인만 읽을 수 있는 파일로 복사한다. 이미 저장된 키 파일은 덮어쓰지 않는다.
if [ -f "$SUPPORT/env" ]; then
    echo "저장된 키를 그대로 씁니다: $SUPPORT/env"
elif [ -f ../.env.local ]; then
    mkdir -p "$SUPPORT"
    install -m 600 ../.env.local "$SUPPORT/env"
fi

pkill -x DeepZ 2>/dev/null || true
mkdir -p "$HOME/Applications"
rm -rf "$INSTALLED"
cp -R "$APP" "$INSTALLED"
open "$INSTALLED"
echo "설치 및 실행 완료: $INSTALLED"
