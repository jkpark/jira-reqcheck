# 실습 6교시 — GitHub Models AI 분석 + 최종 리포트

> **실습 원칙:** 프롬프트를 Copilot Chat에 복사 → 붙여넣기! 코드를 직접 타이핑하지 않습니다.
>
> 🖥️ **실습 환경:** Windows 11 | 터미널: PowerShell

---

## 실습 6교시 (슬라이드 67–78)

---

### [67] 이번 교시 목표

이번 교시에서 만드는 것:

- GitHub Models API로 AI에게 코드 분석 맡기기
- Jira 요구사항 vs PR diff 자동 비교·평가
- 결과를 Markdown 리포트로 자동 생성
- reqcheck check 명령어 하나로 전부 실행!

이번 시간이 끝나면 이런 결과를 볼 수 있어요:

```powershell
PS> .\reqcheck.exe check JIRA-123

🔍 Jira 이슈 조회 중...
📂 PR diff 가져오는 중...
🤖 AI 분석 중...

📊 최종 판정: PARTIAL
✅ 리포트 저장됨: reqcheck-report.md
```

> 💡 이 교시가 끝나면 reqcheck CLI 도구가 완성됩니다! 모든 코드는 Copilot이 생성합니다.

---

### [68] GitHub Models API 개요

GitHub Models란?

GitHub가 제공하는 AI 모델 API 서비스예요. GPT-4.1, Claude 등 여러 모델을 쓸 수 있습니다.
OpenAI API와 같은 형식이라, 한번 배우면 다른 모델에도 바로 적용할 수 있어요.

- 🔗 **엔드포인트:** `https://models.github.ai/inference/chat/completions`
- 🔑 **인증 방법:** `Authorization: Bearer {GitHub PAT}`
- 🛡️ **필요 권한:** PAT 생성 시 `Models: Read` 체크
- 📦 **응답 형식:** OpenAI API와 동일한 JSON 구조

---

### [69] GitHub Models 사용 가능한 모델

| 모델 이름 | 특징 | 추천 용도 |
|-----------|------|-----------|
| `openai/gpt-4.1` | 빠르고 합리적 비용, 코드 분석 능력 우수 | ✅ 실습에서 사용 |
| `openai/gpt-4.1-mini` | 더 빠르고 더 저렴 | 간단한 분석, 비용 절감 |
| `anthropic/claude-3.7-sonnet` | 긴 컨텍스트 처리에 강함 | 대규모 코드 분석 |

> 💡 GitHub Models는 무료 티어에서도 사용할 수 있어요! PAT만 있으면 바로 시작 가능합니다.
> 다만 Rate Limit이 있으니, 대량 호출 시 429 에러 핸들링이 중요합니다.

**🔍 모델 선택 기준:**

- 속도 우선 → gpt-4.1-mini (응답이 빠르고 비용도 적음)
- 정확도 우선 → gpt-4.1 (코드 분석 능력이 뛰어남)
- 긴 코드 분석 → claude-3.7-sonnet (컨텍스트 윈도우가 큼)

---

### [70] Step 8: GitHub Models 호출 코드 생성 — 개요

**무엇을 만드나요?**

GitHub Models API를 호출하는 HTTP 클라이언트를 만듭니다.
이 클라이언트가 AI에게 코드 분석을 요청하는 역할이에요.

만들 함수 2개:
- `Chat()` → 일반 텍스트 응답 받기
- `ChatJSON()` → JSON 구조화 응답 받기

> 📋 **전체 프롬프트는 `prompt_4.md`를 참조하세요**

> 💡 Chat은 자유 텍스트 응답을, ChatJSON은 정해진 JSON 스키마 응답을 받습니다.
> 요구사항 평가 결과를 정확한 구조로 받으려면 ChatJSON이 필수!

---

### [71] Step 8: GitHub Models 호출 코드 생성 — Copilot 프롬프트

📋 Copilot Chat에 복사 & 붙여넣기:

```
Go로 GitHub Models REST API를 호출하는 클라이언트를
internal/models/client.go 에 만들어줘.

엔드포인트: https://models.github.ai/inference/chat/completions
인증: "Authorization: Bearer {token}" 헤더
모델: openai/gpt-4.1
HTTP 타임아웃: 90초

함수 1: Chat(cfg Config, systemPrompt, userPrompt string) (string, error)
 - 일반 텍스트 응답용

함수 2: ChatJSON(cfg Config, systemPrompt, userPrompt string,
         schema map[string]any) ([]byte, error)
 - response_format.type = "json_schema" 으로 설정

에러 처리:
 - 401: "GitHub PAT에 Models:Read 권한이 필요합니다"
 - 429: 3초 대기 후 1회 재시도
```

> ⚠️ 위 프롬프트를 Copilot Chat에 그대로 복사 → 붙여넣기! 코드를 직접 타이핑하지 마세요.

---

### [72] Step 8: 코드 저장 & 빌드 확인

① 코드 저장 후 빌드 확인 (PowerShell):

```powershell
go build ./...
```

에러가 나면? → Copilot에게 에러 메시지를 보여주세요!

② 에러 처리 동작 정리:

| HTTP 상태 | 동작 |
|-----------|------|
| 401 | "GitHub PAT에 Models:Read 권한이 필요합니다" |
| 403 | "GitHub Models 사용 권한이 없습니다" |
| 429 | 3초 대기 후 1회 재시도 |
| 그 외 | "GitHub Models API 오류: HTTP {코드}" |

> 💡 429 에러는 "요청이 너무 많다"는 뜻이에요. AI 모델 API는 호출 횟수 제한이 있어서,
> 짧은 시간에 많이 호출하면 이 에러가 납니다. 재시도 로직이 중요한 이유!

③ ChatJSON 함수 추가 프롬프트:

📋 이어서 Copilot Chat에 붙여넣기:

```
위 Chat 함수에서 응답을 JSON 형식으로 받는
ChatJSON 함수를 추가해줘. response_format.type = "json_schema" 설정
```

---

### [73] Step 9: AI 평가 프롬프트 만들기

AI에게 코드 리뷰를 맡기려면, 명확한 평가 기준이 필요합니다.

📋 Copilot Chat에 복사 & 붙여넣기:

> 📋 **전체 프롬프트: `prompt_4.md` 참조**

```
Jira 요구사항과 GitHub PR diff를 비교해서
요구사항 충족 여부를 평가하는 AI 프롬프트를 만들어줘.

출력 형식은 아래 JSON으로 고정:
{
  "verdict": "PASS 또는 PARTIAL 또는 FAIL",
  "ac_results": [
    {"description": "...", "status": "...", "evidence": "..."}
  ],
  "gaps": ["부족한 점 목록"]
}

중요 규칙:
- diff에 근거가 없으면 반드시 FAIL 처리
- 추측하지 않음, diff에 있는 것만 판단
- 각 항목에 어떤 파일의 어떤 부분이 근거인지 명시
```

> 💡 verdict 종류: PASS(전부 충족) / PARTIAL(일부만 충족) / FAIL(미충족)

---

### [74] Step 9: 평가 로직 코드 생성 (1/2)

Jira 이슈와 PR diff를 받아서 AI 평가를 실행하는 핵심 로직입니다.

📋 Copilot Chat에 복사 & 붙여넣기:

```
Go로 Jira 이슈와 PR diff를 받아서
GitHub Models로 평가하는 함수를
internal/models/evaluator.go 에 만들어줘.

함수: Evaluate(cfg Config, issue JiraIssue,
              diff string) (EvalReport, error)

EvalReport 구조체:
- Verdict string  (PASS / PARTIAL / FAIL)
- ACResults []ACResult
- Gaps []string
```

> ⚠️ 에러 처리와 diff 길이 제한도 포함하세요 (다음 슬라이드에서 계속)

---

### [75] Step 9: 평가 로직 — 에러 처리 & 검증 (2/2)

📋 프롬프트에 추가할 에러 처리:

```
에러 처리:
- 401: "GitHub PAT에 Models:Read 권한이 필요합니다"
- 429: 3초 기다렸다가 1회 재시도

diff 길이 제한:
- 10000자 초과 시 앞 10000자만 사용
- 뒤에 "[diff 일부만 분석]" 추가
```

**처리 흐름 요약:**

1. 1️⃣ Jira 이슈 + diff → 프롬프트 조립
2. 2️⃣ ChatJSON 호출 (JSON Schema 사용)
3. 3️⃣ 응답 JSON → EvalReport 변환
4. 4️⃣ Verdict 유효성 검증 (PASS / PARTIAL / FAIL만 허용)

> 🔑 핵심 포인트: diff가 너무 길면 앞부분만 잘라서 보내요.
> AI가 "추측"으로 판정하지 않도록 System 프롬프트에서 엄격한 규칙을 줍니다.

빌드 확인:

```powershell
# PowerShell에서 빌드 확인
go build ./...

# 에러가 없으면 성공! 🎉
```

---

### [76] Step 10: 리포트 Markdown 파일 생성

📋 Copilot Chat에 복사 & 붙여넣기:

> 📋 **전체 프롬프트: `prompt_5.md` 참조**

```
Go로 EvalReport를 Markdown 파일로
저장하는 internal/report/writer.go 를
만들어줘.

포함 내용:
- ## ReqCheck Report: {이슈키}
- Verdict (PASS/PARTIAL/FAIL)
- AC별 결과 표 (항목, 상태, 근거)
- 부족한 점 목록
- 생성 시각

함수: Write(report EvalReport,
  issue JiraIssue,
  prURL, outputPath string) error

판정별 이모지:
  PASS → ✅ / PARTIAL → ⚠️ / FAIL → ❌
```

📄 **생성되는 리포트 미리보기:**

```markdown
# reqcheck 결과 보고서

**이슈:** JIRA-123 — 로그인 기능 구현
**최종 판정:** ⚠️ PARTIAL

## AC별 결과
| # | 내용        | 결과    | 근거       |
|---|-------------|---------|------------|
| 1 | 이메일 로그인 | ✅ PASS | auth.go:42 |
| 2 | 비밀번호 찾기 | ❌ FAIL | 근거 없음  |

## 미충족 항목
- 비밀번호 찾기 기능 미구현

*자동 생성: reqcheck*
```

> 💡 VS Code에서 `Ctrl+Shift+V`로 Markdown Preview!

---

### [77] Step 11: reqcheck check 통합 커맨드 — 흐름 (1/2)

드디어 모든 조각을 하나로 합칩니다! 🧩

**실행 흐름:**

| Step | 단계 | 설명 |
|------|------|------|
| 1 | 설정 로드 | config.json |
| 2 | Jira 조회 | 이슈 가져오기 |
| 3 | PR URL 추출 | 마지막 URL |
| 4 | diff 가져오기 | MCP + 캐시 |
| 5 | AI 평가 | GitHub Models |
| 6 | 리포트 저장 | report.md |

**Exit Code 규칙:**

| Exit Code | 의미 | PowerShell 확인 방법 |
|-----------|------|---------------------|
| 0 | PASS ✅ — 모든 요구사항 충족 | `$LASTEXITCODE` → 0 |
| 2 | PARTIAL ⚠️ / FAIL ❌ — 미충족 | `$LASTEXITCODE` → 2 |
| 3 | 오류 💥 — 실행 중 에러 발생 | `$LASTEXITCODE` → 3 |

---

### [78] Step 11: check 커맨드 — Copilot 프롬프트 (2/2)

📋 Copilot Chat에 복사 & 붙여넣기:

> 📋 **전체 프롬프트: `prompt_5.md` 참조**

```
reqcheck check JIRA-123 커맨드를 구현하는
cmd/check.go 를 만들어줘.

흐름:
1. config.json 로드
2. Jira에서 이슈 조회
3. PR URL 추출 (마지막 URL 사용)
4. MCP로 diff 가져오기 (캐시 우선)
5. AI 평가
6. report.md 저장 + 터미널에 요약 출력

Exit code: PASS=0, PARTIAL/FAIL=2, 오류=3
--output 플래그로 저장 경로 변경 가능
```

> 💡 생성 후 `go build ./...` 으로 빌드 확인!

---

### [79] 최종 테스트 (Windows 11 PowerShell)

모든 것을 연결해서 실행합니다:

```powershell
# 1. 빌드
go build -o reqcheck.exe .

# 2. 실행
.\reqcheck.exe check JIRA-123

# 3. 리포트 확인
Get-Content reqcheck-report.md

# 4. exit code 확인
$LASTEXITCODE
# 0=PASS, 2=PARTIAL/FAIL, 3=에러
```

**예상 결과:**

```
🔍 Jira 이슈 조회 중...
🎫 이슈: JIRA-123 — 로그인 기능 구현
📂 PR diff 가져오는 중...
📄 diff: 2847자
🤖 AI 분석 중...
📝 리포트 작성 중...
✅ 리포트 저장됨: reqcheck-report.md
📊 최종 판정: PARTIAL
```

> ⚠️ Windows에서 exit code 확인: `$LASTEXITCODE` (bash의 `echo $?` 대신)

⚠️ 실행 전 확인사항:
- `reqcheck init` 으로 토큰이 설정되어 있어야 해요
- 또는 fixture 모드: `$env:REQCHECK_FIXTURE=1`

---

### [80] Fixture 모드로 테스트 (실제 API 없이!)

**Fixture 모드란?**

- 실제 Jira/GitHub API 없이 테스트 데이터로 동작하는 모드
- 로컬에서 전체 흐름을 확인할 때 유용해요
- 환경변수 하나만 설정하면 바로 사용 가능!

```powershell
# PowerShell에서 fixture 모드 실행

# 1) 환경변수 설정
$env:REQCHECK_FIXTURE = 1

# 2) 실행
.\reqcheck.exe check TEST-123 `
  https://github.com/org/repo/pull/1

# 3) 환경변수 해제 (테스트 후)
Remove-Item Env:\REQCHECK_FIXTURE
```

먼저 fixture 파일을 만들어야 해요.

📋 Copilot Chat에 복사 & 붙여넣기:

```
reqcheck 개발을 위한 테스트용 fixture 파일들을 만들어줘.

testdata/fixture-diff.txt: 간단한 Go 파일 추가 PR diff 예시
testdata/fixture-jira.json: Jira 이슈 JSON 예시
  (key: "TEST-123", summary: "로그인 기능 구현")
```

> 💡 fixture 모드에서는 실제 API를 호출하지 않으므로, 토큰 설정 없이 바로 테스트할 수 있어요!

---

### [81] GitHub Actions 연동 (옵션) — 1/2

**왜 GitHub Actions와 연동하나요?**

- PR 올릴 때마다 수동 실행은 번거로움!
- GitHub Actions로 연동하면:
  - PR 생성 시 자동으로 요구사항 검증 실행
  - 결과가 FAIL이면 워크플로 실패 처리
  - 리포트가 Artifacts에 자동 업로드

**자동화 흐름:**

1. 🔀 PR 생성/업데이트
2. 📋 PR 제목에서 Jira 키 추출
3. 🤖 reqcheck check 자동 실행
4. 📊 결과에 따라 Pass/Fail
5. 📎 report.md Artifacts 업로드

> 💡 PR 제목 규칙: `[JIRA-123] 기능 구현` 형식으로 작성하면,
> Actions가 자동으로 Jira 키를 추출해서 reqcheck를 실행합니다!

---

### [82] GitHub Actions 연동 — Copilot 프롬프트 (2/2)

📋 Copilot Chat에 복사 & 붙여넣기:

```
reqcheck check를 GitHub Actions에서 실행하는
.github/workflows/reqcheck.yml 을 만들어줘.

- PR 제목에서 Jira 이슈 키 추출
  (형식: [JIRA-123] 제목)
- reqcheck check 실행
- 결과 FAIL이면 워크플로 실패 처리
- 토큰은 환경변수:
  JIRA_API_TOKEN, GITHUB_PAT
- report.md 를 Actions Artifacts에 업로드
```

**필요한 Repository Secrets 설정:**

| Secret 이름 | 설명 | 예시 |
|-------------|------|------|
| `REQCHECK_JIRA_URL` | Jira Cloud URL | `https://yourteam.atlassian.net` |
| `REQCHECK_JIRA_EMAIL` | Jira 로그인 이메일 | `dev@company.com` |
| `REQCHECK_JIRA_TOKEN` | Jira API 토큰 | (Jira에서 생성) |
| `REQCHECK_GITHUB_PAT` | GitHub PAT (Models:Read) | (GitHub에서 생성) |

---

### [83] 오늘 전체 정리

**우리가 Copilot 프롬프트만으로 만든 것:**

```
reqcheck/
├── cmd/           ← CLI 커맨드들
│   ├── root.go
│   ├── init.go    ← 초기 설정
│   ├── jira.go    ← Jira 조회
│   ├── pr.go      ← PR diff
│   └── check.go   ← 통합 검증 ⭐
├── internal/
│   ├── config/    ← 설정 관리
│   ├── jira/      ← Jira API 연동
│   ├── github/    ← MCP + URL 파싱
│   ├── models/    ← GitHub Models AI
│   └── report/    ← 리포트 생성
├── main.go
└── .github/workflows/
    ├── ci.yml     ← 테스트 + 빌드
    └── check.yml  ← PR 자동 검증
```

**이 도구가 팀에 주는 가치:**

- 🔍 **PR 리뷰 자동 보조** — 요구사항 충족 여부를 AI가 먼저 검증해서 리뷰어의 시간을 절약합니다.
- ⚡ **요구사항 누락 조기 발견** — 개발 초기에 빠진 기능을 발견해서 나중에 수정하는 비용을 줄입니다.
- 💬 **리뷰어 질문 자동 생성** — AI가 의미 있는 질문을 만들어서 더 효과적인 코드 리뷰가 가능합니다.

---

### [84] 오늘 배운 핵심

- ✅ GitHub Models API로 AI 코드 분석을 자동화했습니다
- ✅ Jira 요구사항 vs PR diff를 AI가 비교·평가합니다
- ✅ 결과를 Markdown 리포트로 자동 생성합니다
- ✅ reqcheck check 명령 하나로 전체 파이프라인 실행
- ✅ GitHub Actions로 CI/CD 자동화까지 완성!

> 수고하셨습니다! 🎉
> Copilot 프롬프트만으로 Go 언어 CLI 도구를 처음부터 끝까지 만들었습니다.

---

## 강사용 데모 스크립트

---

### 데모 1 (4교시) — Jira 이슈 조회

```powershell
.\reqcheck.exe init           # 토큰 입력 (화면 비노출 확인)
.\reqcheck.exe jira get JIRA-123
```

캡처 포인트: summary + PR URL 추출 결과

---

### 데모 2 (5교시) — MCP PR diff

```powershell
.\reqcheck.exe pr diff https://github.com/org/repo/pull/42
Get-Content .reqcheck_cache\pr-42.diff | Select-Object -First 30
```

캡처 포인트: "diff 가져오기 성공" + 요약 출력

---

### 데모 3 (6교시) — 최종 리포트

```powershell
.\reqcheck.exe check JIRA-123
```

VS Code에서 `reqcheck-report.md` Preview로 열기 (`Ctrl+Shift+V`)

캡처 포인트: Verdict + AC 표 + `$LASTEXITCODE`

---
