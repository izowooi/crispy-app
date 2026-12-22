# AGENTS.md — crispy-app (Layer 2)

상위 지침은 `../AGENTS.md`(L1, `/Users/izowooi/git/AGENTS.md`)를 따른다. 하위 폴더에 `AGENTS.md`가 있으면 그 지침을 우선한다.

`crispy-app`은 로컬에서 쓰는 데스크톱 앱을 모은 **공개 모노레포**다(`https://github.com/izowooi/crispy-app.git`, `main`에서 작업). 공개 저장소이므로 개인 경로·계정·내부 주소·비밀값이 커밋에 들어가지 않게 한다.

## 프로젝트

각 앱은 독립적으로 빌드한다. 실행·검증·배포 방법은 그 앱의 문서가 원본이다.

| 폴더 | 무엇 | 먼저 읽을 문서 |
|---|---|---|
| `disk-lens` | DiskLens — 디스크 용량 시각화 (macOS·Windows, Rust) | `README.md`, `WINDOWS.md` |
| `disk-lens-appstore` | DiskZ — DiskLens의 Mac App Store 판 | `AGENTS.md` |
| `sua-view` | Sua View — 이미지·만화 압축 파일 뷰어 | `README.md` |
| `obsidian-disk` | Obsidian Disk — Windows 디스크 벤치마크 (Rust) | `README.md`, `VERIFICATION.md` |
| `deepz` | DeepZ — ⌘C 두 번으로 번역을 띄우는 앱 (macOS·Windows, 서버 포함) | `README.md` |
| `deepz-appstore` | DeepZ의 Mac App Store 판 | `README.md` |
| `cli-update` | ai-cli-update — AI CLI·데스크탑 앱 자동 업데이트 (macOS, bash) | `AGENTS.md`, `README.md` |

## 공통 규칙

- `target/`, `dist/`, `local/`, `ref/`는 Git에서 제외한다. 빌드 산출물을 커밋하지 않는다.
- 스토어 업로드와 앱 비밀값은 저장소 밖 `~/git/.auth/`의 파일을 읽는다. 파일별 용도는 `~/git/AUTH.md`, 업로드 도구는 L1의 "공용 도구 인덱스"를 본다.
- 앱을 추가하거나 버전·설명이 바뀌면 루트 `README.md`의 표와 `~/git/PROJECTS.md`를 함께 고친다.
- 새 앱 폴더에 `AGENTS.md`를 두면 같은 폴더에 `CLAUDE.md`(`@AGENTS.md` 한 줄)를 함께 둔다.
