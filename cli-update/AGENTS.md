# ai-cli-update (Layer 3)

상위 지침은 `../AGENTS.md`(L2)를 따른다. 사용법과 동작은 [README.md](README.md)가 원본이고, 여기에는 고칠 때 알아야 할 것만 적는다.

| 파일 | 역할 |
|---|---|
| `bin/ai-cli-update` | 전부. 업데이트, 예약(`enable`), 상태, 제거. `~/.local/bin/`에 복사된다 |
| `install.sh` | 받아서 복사하고 `enable`을 부른다. `curl \| bash`로도 실행된다 |
| `tests/run.sh` | 가짜 CLI·앱·피드·launchd 시험 |

## 검증

```sh
uvx --from shellcheck-py shellcheck bin/ai-cli-update install.sh tests/run.sh
./tests/run.sh
```

`main`에 push하면 곧바로 설치 명령(raw 주소)의 내용이 된다. 시험을 통과한 것만 push한다.

## 정한 것과 이유

- **bash 3.2 + macOS 기본 도구만 쓴다.** 누구나 설치 없이 쓰게 하기 위해서다. 연관 배열, `mapfile`, `jq`, `python3`를 쓰지 않는다.
- **CLI는 공식 `update` 명령에 맡긴다.** 예외는 Homebrew(`brew upgrade`)다. Homebrew의 agy는 링크가 아니라 래퍼 스크립트여서 내용으로 판별한다.
- **앱은 경로와 번들 ID를 함께 본다.** `com.openai.codex`는 `ChatGPT.app`과 옛 `Codex.app`이 같이 쓰고, `ChatGPT.app`이라는 이름은 ChatGPT Classic(`com.openai.chat`)도 쓴다.
- **열린 앱은 끄지 않는다.** 자체 업데이트(Claude는 Squirrel, ChatGPT는 Sparkle)와 부딪히지 않게 그 프로세스도 실행 중으로 본다.
- **앱 교체는 같은 볼륨 안의 이름 바꾸기다.** 앱 옆 `.ai-cli-update.*`에서 준비하고, 도중에 죽어도 다음 실행 때 원래 앱을 되돌린다.
- **설정은 LaunchAgent plist의 `EnvironmentVariables`에만 있다.** 손으로 실행할 때도 거기서 읽는다.
- **놓친 날은 `RunAtLoad` + 마지막 성공 시각으로 챙긴다.** 실패한 날은 다음 로그인이나 다음 예약 때 다시 시도한다.
- 라벨 `local.ai-cli-update`와 설치 경로는 1.x와 같다. 바꾸면 예전 설치본이 남는다.

## 바뀌면 깨지는 외부 계약

- Claude 앱 피드 `downloads.claude.ai/releases/darwin/universal/RELEASES.json`, 팀 ID `Q6L2SF6YDW`
- ChatGPT 앱 피드 `persistent.oaistatic.com/codex-app-prod/appcast.xml`(Intel은 `appcast-x64.xml`), 팀 ID `2DC432GLL2`

실제 앱 교체를 시험할 때는 `/Applications/<시험 폴더>/`에 옛 앱을 복사하고 `AI_CLI_APP_DIRS`로 가리켜 launchd에서 실행한다. 터미널에서 되는 교체가 launchd에서는 권한 때문에 막힐 수 있다.
