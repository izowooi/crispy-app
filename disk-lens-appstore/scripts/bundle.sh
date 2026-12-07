#!/bin/sh
# Mac App Store 용 샌드박스 앱을 만든다.
#
#   ./scripts/bundle.sh
#       임시 서명(ad-hoc)으로 dist/DiskZ.app 을 만든다. 샌드박스는 켜져 있어 내 Mac 에서 동작을 확인할 수 있다.
#
#   SIGN_APP="Apple Distribution: 이름 (팀ID)" \
#   SIGN_PKG="3rd Party Mac Developer Installer: 이름 (팀ID)" \
#   PROFILE=~/Downloads/DiskZ.provisionprofile \
#   BUILD=1 ./scripts/bundle.sh
#       배포용 인증서로 서명하고 dist/DiskZ-<버전>.pkg 까지 만든다. 이 pkg 를 Transporter 로 올린다.
#       BUILD 는 올릴 때마다 1씩 키운다.
set -eu
cd "$(dirname "$0")/.."
export MACOSX_DEPLOYMENT_TARGET=12.0
BUNDLE_ID=com.zowoo.app.disklens
BUILD=${BUILD:-1}
# 오류 위치 문자열에 내 홈 폴더 경로(계정 이름)가 들어가지 않게 한다.
export RUSTFLAGS="--remap-path-prefix=$HOME=/home --remap-path-prefix=$PWD=/diskz"
cargo build --locked --release
./scripts/check-binary.sh target/release/disk-lens-appstore
version=$(sed -n 's/^version = "\([^"]*\)"$/\1/p' Cargo.toml)
test -n "$version"
app="dist/DiskZ.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
swift scripts/make-icon.swift dist/DiskZ.iconset
iconutil --convert icns --output "$app/Contents/Resources/DiskZ.icns" dist/DiskZ.iconset
cp target/release/disk-lens-appstore "$app/Contents/MacOS/DiskZ"
cp licenses/THIRD-PARTY-NOTICES-macOS.txt "$app/Contents/Resources/THIRD-PARTY-NOTICES.txt"
cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>DiskZ</string>
<key>CFBundleDisplayName</key><string>DiskZ</string>
<key>CFBundleDevelopmentRegion</key><string>en</string>
<key>CFBundleLocalizations</key><array><string>en</string><string>ko</string><string>zh-Hans</string><string>ja</string><string>de</string><string>fr</string><string>it</string><string>es</string><string>ar</string><string>pl</string><string>ru</string></array>
<key>CFBundleIconFile</key><string>DiskZ.icns</string>
<key>CFBundleIdentifier</key><string>$BUNDLE_ID</string>
<key>CFBundleVersion</key><string>$BUILD</string>
<key>CFBundleShortVersionString</key><string>$version</string>
<key>CFBundleExecutable</key><string>DiskZ</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
<key>CFBundleSupportedPlatforms</key><array><string>MacOSX</string></array>
<key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
<key>LSMinimumSystemVersion</key><string>12.0</string>
<key>NSHighResolutionCapable</key><true/>
<key>ITSAppUsesNonExemptEncryption</key><false/>
</dict></plist>
PLIST
# App Store 는 lproj 폴더를 보고 지원 언어를 표시한다.
for language in en ko zh-Hans ja de fr it es ar pl ru; do
    mkdir -p "$app/Contents/Resources/$language.lproj"
    printf '"CFBundleName" = "DiskZ";\n"CFBundleDisplayName" = "DiskZ";\n' > "$app/Contents/Resources/$language.lproj/InfoPlist.strings"
done

entitlements=$(mktemp)
trap 'rm -f "$entitlements"' EXIT
if [ -n "${SIGN_APP:-}" ]; then
    : "${PROFILE:?배포용 서명에는 PROFILE(프로비저닝 프로파일 경로)이 필요합니다}"
    team=$(printf '%s' "$SIGN_APP" | sed -n 's/.*(\([A-Z0-9]*\))$/\1/p')
    test -n "$team"
    cp "$PROFILE" "$app/Contents/embedded.provisionprofile"
    identity="<key>com.apple.application-identifier</key><string>$team.$BUNDLE_ID</string>
<key>com.apple.developer.team-identifier</key><string>$team</string>"
else
    identity=""
fi
cat > "$entitlements" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>com.apple.security.app-sandbox</key><true/>
<key>com.apple.security.files.user-selected.read-only</key><true/>
$identity
</dict></plist>
PLIST
# 내려받은 파일에 붙는 격리 표시 같은 확장 속성을 지우고 서명한다.
/usr/bin/xattr -cr "$app"
codesign --force --options runtime --entitlements "$entitlements" --sign "${SIGN_APP:--}" "$app"
codesign --verify --strict "$app"
printf '%s\n' "Built: $app"
if [ -n "${SIGN_PKG:-}" ]; then
    pkg="dist/DiskZ-$version.pkg"
    productbuild --component "$app" /Applications --sign "$SIGN_PKG" "$pkg"
    printf '%s\n' "Built: $pkg"
fi
