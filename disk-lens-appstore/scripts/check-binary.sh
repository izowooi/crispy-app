#!/bin/sh
# 실행 파일에 App Store 심사에서 걸리는 것이 남아 있는지 확인한다. 하나라도 있으면 실패한다.
#   ./scripts/check-binary.sh target/release/disk-lens-appstore
# 2026-11 에 "non-public API _CGSSetWindowBackgroundBlurRadius" 로 거절된 뒤에 만들었다.
set -eu
binary="${1:?실행 파일 경로를 주세요}"
failed=0
report() {
    if [ -n "$2" ]; then
        printf '%s\n%s\n' "실패: $1" "$2" >&2
        failed=1
    fi
}
# CGS 로 시작하는 CoreGraphics 함수는 모두 비공개다. (CGSize 는 자료형이라 함수 심볼로 나오지 않는다.)
report "비공개 CoreGraphics 함수를 부릅니다" "$(nm -u "$binary" | grep -E '_CGS[A-Z]' || true)"
# 밑줄로 시작하는 Objective-C 셀렉터는 Apple 내부용이다.
report "비공개 Objective-C 셀렉터가 있습니다" \
    "$(strings -a "$binary" | grep -E '^_[a-z]{2,}[A-Z][A-Za-z]{2,}(:([a-zA-Z]+:)*)?$' || true)"
report "이 Mac 의 홈 폴더 경로가 들어 있습니다" "$(strings -a "$binary" | grep -m 3 '/Users/' || true)"
[ "$failed" -eq 0 ] || exit 1
printf '%s\n' "확인: 비공개 API, 홈 폴더 경로 없음 ($binary)"
