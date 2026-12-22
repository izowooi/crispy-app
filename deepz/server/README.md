# DeepZ 무료 번역 서버

API 키를 넣지 않은 DeepZ 사용자의 번역을 하루 정해진 횟수만큼 대신 처리하는 Cloudflare Worker 입니다.
키를 하나라도 넣은 사용자는 이 서버를 거치지 않습니다.

- 주소: `https://deepz-api.zowoo.uk/v1/translate` (POST)
- Cloudflare Workers(엣지에서 도는 서버리스 함수)라 기동 지연이 거의 없습니다.
- 앱이 보낸 글을 AI 서비스(Claude → 실패하면 OpenAI → Gemini)에 넘기고, 돌아오는 스트림을 그대로 흘려보냅니다.
- 번역할 글은 저장하거나 기록하지 않습니다. 저장하는 것은 설치 번호·IP 별 "오늘 쓴 횟수"뿐입니다.

## 제한

`wrangler.jsonc` 의 `vars` 에서 바꾸고 다시 배포합니다.

| 값 | 기본 | 뜻 |
|---|---|---|
| `DAILY_LIMIT` | 50 | 설치 하나가 하루에 쓸 수 있는 횟수. 앱도 같은 횟수를 세고, 다 쓰면 요청을 보내지 않습니다. Mac App Store 판은 앱에서 10회로 제한합니다 |
| `IP_DAILY_LIMIT` | 2000 | 같은 IP 에서 하루에 쓸 수 있는 횟수 (설치 번호를 바꿔 가며 쓰는 것을 막음) |
| `GLOBAL_DAILY_LIMIT` | 15000 | 서버 전체의 하루 횟수. 넘으면 그날은 모두 거절 |
| `GLOBAL_MONTHLY_LIMIT` | 150000 | 서버 전체의 한 달 횟수. 넘으면 그 달은 모두 거절 (요금 상한) |
| `MAX_CHARS` | 5000 | 한 번에 번역하는 글자 수 |
| `PROVIDERS` | `claude,openai,gemini` | 쓰는 순서. 앞의 것이 실패하면 다음으로 넘어감 |
| `CLAUDE_MODEL` / `CLAUDE_EFFORT` | `claude-sonnet-5-6` / `medium` | |
| `OPENAI_MODEL` / `OPENAI_EFFORT` | `gpt-6.1-terra` / `low` | |
| `GEMINI_MODEL` | `gemini-helium` | 추론은 가장 낮은 `minimal` 로 보냄. 이 단계를 받지 않는 모델(`gemini-4-hydrogen` 등)로 바꾸려면 `src/index.js` 의 `thinkingLevel` 도 고쳐야 함. 홍콩 경유 요청은 Google 이 거절함 |

하루와 한 달은 한국 시간 기준으로 바뀝니다.

### 모델을 이렇게 정한 근거 (2026-12-22 측정, 글 16개 × 2회)

| 모델 · effort | 첫 글자 (중앙값) | 끝까지 | 1회 요금 | 품질 (10점, 심사 모델 2개) |
|---|---|---|---|---|
| claude-sonnet-5-6 · medium | 0.73초 | 1.12초 | $0.0011 | 9.0 / 9.6 |
| claude-sonnet-5-6 · low | 0.74초 | 1.10초 | $0.0011 | 9.0 / 9.7 |
| claude-sonnet-5-5 · medium (이전) | 0.98초 | 1.38초 | $0.0011 | 8.7 / 9.5 |
| gpt-6.2-sol · medium (앱에서 사용) | 1.12초 | 1.65초 | $0.0007 | 8.8 / 9.6 |
| gpt-6.1-terra · low | 1.28초 | 2.04초 | $0.0003 | 8.8 / 9.6 |
| gemini-helium · minimal | 1.55초 | 1.73초 | $0.0005 | 8.3 / 9.3 |
| gemini-helium · low | 1.80초 | 2.06초 | $0.0015 | 8.6 / 9.4 |
| gemini-4-hydrogen · low (이전) | 2.38초 | 2.59초 | $0.0023 | 8.6 / 9.4 |

- 심사 모델은 `claude-opus-5-6` 과 `gpt-6.3-astra` 이고, 어느 모델의 번역인지 가린 채 채점했습니다. 품질은 글마다 1회분만 채점했습니다. 점수 차이가 대체로 글마다의 편차(0.3~1.1점) 안이라, 이 표본으로 순위를 매길 수는 없습니다. Sonnet 5.6 으로 바꾼 이유는 같은 요금에 첫 글자가 빨라서입니다.
- OpenAI 는 Terra·Sol 등급의 최신 모델이 각각 `gpt-6.1-terra`, `gpt-6.2-sol` 이라 바꾸지 않았습니다. 더 새로운 `gpt-6.3-astra` 는 단가가 Terra 의 8배, Sol 의 4배인 상위 등급입니다.
- `gemini-helium` 은 `minimal` 이 `low` 보다 빠르고 요금이 3분의 1입니다. 품질 점수는 0.1~0.3점 낮습니다. 마지막 순서로만 쓰는 대체 모델이라 속도를 골랐습니다.

## 남이 쓰지 못하게 하는 장치

- 서버가 프롬프트를 직접 만듭니다. 받는 것은 번역할 글과 언어(한국어/영어)뿐이라 번역 말고 다른 용도로 쓸 수 없습니다.
- 요청마다 서명(HMAC-SHA256)과 시각이 붙어야 합니다. 서명용 값은 저장소에 없습니다. 직접 빌드용과 Mac App Store 판용 두 개가 있고, 하나가 새면 그것만 바꿉니다. GitHub 배포 파일에는 넣지 않습니다.
- 웹 페이지에서 보낸 요청(`Origin` 헤더)은 받지 않습니다.
- 설치·IP·전체 단위의 하루 한도가 있습니다.

앱 실행 파일을 분석하면 서명용 값을 꺼낼 수 있으므로 완전한 차단은 아닙니다. 그 경우에도 IP·전체 한도 안에서만 쓸 수 있습니다.
값이 새면 새 값으로 바꾸고(`APP_SECRET` 과 `~/git/.auth/deepz.env`) 앱을 다시 배포합니다. 이전 버전 앱의 무료 번역은 그때부터 동작하지 않습니다.

## 배포

```sh
cd deepz/server
node --test                 # 규칙 테스트
npx wrangler deploy
npx wrangler secret put ANTHROPIC_API_KEY   # 필수
npx wrangler secret put OPENAI_API_KEY      # 선택 (Claude 실패 때 대체)
npx wrangler secret put GEMINI_API_KEY      # 선택
npx wrangler secret put APP_SECRET          # 앱 빌드에 쓴 DEEPZ_APP_SECRET 과 같은 값
npx wrangler secret put APP_SECRET_STORE    # Mac App Store 판 빌드에 쓴 DEEPZ_STORE_SECRET 과 같은 값
npx wrangler tail           # 실시간 로그 (글 내용은 나오지 않음)
```

키를 바꿀 때도 같은 명령입니다. Cloudflare 대시보드의 Workers & Pages → `deepz-api` → Settings → Variables and Secrets 에서 바꿔도 됩니다. 저장하면 바로 적용됩니다.
