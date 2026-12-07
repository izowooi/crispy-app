# DiskZ (disk-lens-appstore) AGENTS.md

DiskLens 의 Mac App Store 판이다. 스토어 이름은 **DiskZ**, 번들 ID 는 `com.zowoo.app.disklens`, 공개 저장소 `izowooi/crispy-app` 의 `main` 에 바로 커밋한다.
세션 기록이 없어도 이 문서만 보고 빌드부터 심사 제출까지 할 수 있게 적는다. 절차가 바뀌면 이 문서를 고친다.

## 관련 폴더

| 경로 | 내용 |
|---|---|
| `~/git/crispy-app/disk-lens-appstore` | 여기. App Store 판 (샌드박스, macOS 전용) |
| `~/git/crispy-app/disk-lens` | 직접 다운로드판 (공개). 코드를 공유하지 않고 각각 고친다 |
| `~/git/solo-app/disk-lens` | 처음 만들던 비공개 저장소. 참고만 하고 고치지 않는다 |
| `~/git/tools/mac-appstore-upload` | 공용 업로드 도구. 원본은 `scripts/upload.sh` |
| `~/git/.auth/testflight.env` | App Store Connect API 키 설정. 내용을 출력하거나 커밋하지 않는다 |

## 빌드부터 심사 제출까지

```sh
# 1. 확인
cargo fmt --check && cargo clippy --locked --all-targets -- -D warnings && cargo test --locked

# 2. 내 Mac 에서 실행해 보기 (임시 서명, 샌드박스 켜짐)
./scripts/bundle.sh && open dist/DiskZ.app

# 3. 지금 상태 보기: 마지막으로 올린 빌드 번호를 확인한다
scripts/asc.py status

# 4. 배포용 pkg 만들기: BUILD 는 마지막 번호 + 1
SIGN_APP="Apple Distribution: JONG WOO PARK (RFQ2JUE4LX)" \
SIGN_PKG="3rd Party Mac Developer Installer: JONG WOO PARK (RFQ2JUE4LX)" \
PROFILE="$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles/8807f5b1-aa1f-490f-86c5-7e52421b889a.provisionprofile" \
BUILD=3 ./scripts/bundle.sh

# 5. Apple 검증 후 업로드
~/git/tools/mac-appstore-upload/upload.sh dist/DiskZ-1.0.0.pkg

# 6. 처리가 끝나기를 기다렸다가 버전에 붙이고 심사에 제출 (거절된 이전 제출은 취소한다)
scripts/asc.py submit 3
```

- 프로파일 이름은 `disklens_release` 이고 2027-08-23 에 만료된다. 파일 이름이 바뀌었으면 `security cms -D -i <파일>` 로 이름을 확인한다.
- 배포용 서명 앱은 내 Mac 에서 실행되지 않는다(오류 163). 실행 확인은 2번의 임시 서명 빌드로 한다.
- `scripts/asc.py` 는 PyJWT 가 필요하다. 스토어 문구와 스크린샷은 `store/` 에 있고, 심사 메모는 `scripts/asc.py notes` 로 넣는다.
- 새 버전(예: 1.0.1)을 낼 때는 `Cargo.toml` 의 `version` 을 올리고 App Store Connect 에 그 버전을 먼저 만든다. `asc.py` 는 버전을 만들지 않는다.

## 심사에서 걸리는 것

`scripts/bundle.sh` 는 빌드 직후 `scripts/check-binary.sh` 를 돌려 아래가 있으면 멈춘다. 이 검사를 끄거나 건너뛰지 않는다.

- `CGS…` 로 시작하는 비공개 CoreGraphics 함수
- 밑줄로 시작하는 Objective-C 셀렉터 (Apple 내부용)
- 이 Mac 의 홈 폴더 경로 (`/Users/…`)

비공개 API 는 우리 코드가 아니라 `winit` 에서 왔다. 그래서 `vendor/winit` 에 고친 사본을 두고 `Cargo.toml` 의 `[patch.crates-io]` 로 쓴다. 바꾼 내용은 `vendor/README.md` 에 있다. `eframe`·`winit` 버전을 올리면 사본을 다시 만들고 검사를 통과하는지 본다.

## 심사 이력

| 날짜 | 빌드 | 결과 |
|---|---|---|
| 2026-11-28 | 1.0 (1) | 거절. 자동 검사에서 비공개 API `_CGSSetWindowBackgroundBlurRadius` (winit 의 `set_blur`) |
| 2026-12-07 | 1.0 (2) | 재제출. winit 사본에서 `CGS…` 호출, 비공개 커서 셀렉터, `_wantsKeyDownForEvent:` 를 빼고, 홈 폴더 경로와 쓰지 않는 "전체 디스크 접근" 문구를 지웠다. 심사 메모도 넣었다 |

## 커밋할 때

- 공개 저장소다. `dist/`, `target/`, `.auth/`, 키·프로파일·`.env` 는 커밋하지 않는다. 팀 ID 와 인증서 이름은 서명에 드러나는 값이라 적어도 된다.
- `git add` 는 이 폴더 안의 파일만 이름을 적어서 한다.
