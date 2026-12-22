# ai-cli-update

**한국어** | [English](README.en.md) | [简体中文](README.zh-CN.md)

Claude Code, Codex, Antigravity(agy)를 매일 자동으로 최신 버전으로 유지합니다. Claude와 ChatGPT(Codex) 데스크탑 앱도 함께 챙깁니다. 한 번 설치하면 더 할 일이 없습니다.

macOS 12.3 이상에서 동작하며, 따로 설치해야 하는 것은 없습니다.

## 설치

터미널에 붙여 넣으세요. `sudo`는 필요 없습니다.

```bash
curl -fsSL https://raw.githubusercontent.com/izowooi/crispy-app/main/cli-update/install.sh | bash
```

바로 첫 업데이트를 시작하고, 그다음부터 매일 09:30에 실행합니다. 다른 시각을 원하면 이렇게 설치하세요.

```bash
curl -fsSL https://raw.githubusercontent.com/izowooi/crispy-app/main/cli-update/install.sh | bash -s -- --at 08:00
```

이 도구 자체를 최신으로 올릴 때도 첫 번째 명령을 다시 실행하면 됩니다. 정해 둔 시각과 설정은 유지됩니다.

## 사용

| 명령 | 하는 일 |
|---|---|
| `ai-cli-update` | 지금 모두 업데이트 |
| `ai-cli-update status` | 예약, 마지막 성공 시각, 설치된 버전 보기 |
| `ai-cli-update enable --at 08:00` | 시각 바꾸기 |
| `ai-cli-update enable --no-apps` | 데스크탑 앱은 제외 (되돌리기: `--apps`) |
| `ai-cli-update log` | 최근 기록 보기 |
| `ai-cli-update uninstall` | 제거 |

`command not found`가 나오면 `~/.local/bin/ai-cli-update`로 실행하세요.

## 무엇을 어떻게 업데이트하나

| 대상 | 방법 |
|---|---|
| `claude`, `codex`, `agy` | 각 도구의 공식 `update` 명령. Homebrew로 설치했다면 `brew upgrade` |
| Claude 앱, ChatGPT(Codex) 앱 | 앱이 꺼져 있을 때 공식 서버에서 받아 교체 |

- 설치된 것만 업데이트합니다. 없는 도구를 새로 설치하지 않습니다.
- 여러 도구를 동시에 업데이트하고, 하나가 실패해도 나머지는 계속합니다.
- 버전이 바뀌었거나 실패했을 때만 알림을 띄웁니다.
- 예약 시각에 맥이 잠들어 있었다면 깨어날 때, 꺼져 있었다면 다음에 로그인할 때 실행합니다.
- 알림과 안내는 macOS 언어에 따라 한국어, 영어, 중국어로 나옵니다.

### 데스크탑 앱

- **열려 있는 앱은 끄지 않습니다.** 두 앱 모두 자체 업데이트 기능이 있어, 열려 있을 때는 그 기능에 맡깁니다.
- 받은 앱은 개발사 서명, 버전, Apple 공증을 확인한 뒤에만 교체합니다. 교체에 실패하면 원래 앱으로 되돌립니다.
- Codex 데스크탑 앱은 2026년에 ChatGPT 앱으로 합쳐졌습니다. 예전 `Codex.app`만 있다면 파일 이름은 그대로 두고 내용을 새 앱으로 바꿉니다.
- ChatGPT Classic과 Gemini 앱은 다루지 않습니다.

## 자주 묻는 질문

**작업 중인 CLI가 끊기나요?**
공식 설치본은 열려 있는 세션을 끊지 않습니다. 세션은 쓰던 버전으로 계속 돌고, 다시 열면 새 버전이 적용됩니다. npm이나 Homebrew로 설치했다면 쓰던 파일이 바뀔 수 있으니 작업하지 않는 시각을 고르세요.

**알림이 보이지 않아요.**
시스템 설정 > 알림에서 "스크립트 편집기"를 허용하세요.

**"앱 관리에서 bash를 허용하세요"라는 알림이 나왔어요.**
시스템 설정 > 개인정보 보호 및 보안 > 앱 관리에서 `bash`를 켜세요. 원하지 않으면 `ai-cli-update enable --no-apps`로 데스크탑 앱을 제외하세요.

**fnm, volta, mise로 Node를 바꿨어요.**
`ai-cli-update enable`을 다시 실행하세요. nvm은 자동으로 따라갑니다.

**쓰던 CLI를 지웠더니 실패 알림이 와요.**
`ai-cli-update enable`을 다시 실행하면 지금 설치된 도구만 확인합니다.

**회사 프록시를 써요.**
`HTTPS_PROXY` 같은 환경 변수가 설정된 터미널에서 설치하면 자동 실행에도 적용됩니다.

## 개발

```bash
./install.sh      # 받은 소스로 설치
./tests/run.sh    # 가짜 CLI와 앱으로 시험. 실제 도구와 네트워크는 쓰지 않습니다
```

라이선스: [MIT](../LICENSE). 각 도구의 개발사와 관련이 없는 비공식 도구입니다.
