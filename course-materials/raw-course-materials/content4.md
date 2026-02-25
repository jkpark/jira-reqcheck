# 실습 4교시 — Go CLI 뼈대 + Jira 연동

> **실습 원칙:** 코드를 직접 타이핑하지 않습니다. 교안의 프롬프트를 복사 → Copilot Chat에 붙여넣기 → 결과를 파일에 저장

---

## 실습 4교시 (슬라이드 43–55)

🖥️ **실습 환경:** Windows 11 | PowerShell | VS Code | Go 1.22+

💡 막히면 바로 손 드세요! 강사가 도와드립니다. 속도보다 이해가 중요합니다.

---

### [43] 실습 시작: 이번 교시가 끝나면 이게 됩니다

4교시가 끝나면, 터미널에서 Jira 이슈를 조회할 수 있습니다:

```powershell
PS> .\reqcheck.exe jira get JIRA-123

✅ 이슈 조회 성공
제목: 사용자 로그인 기능 구현
PR: https://github.com/org/repo/pull/42
```

📝 **이번 교시에서 만들 것:**

| Step | 내용 |
|------|------|
| Step 1 | 프로젝트 폴더 만들기 + Go 초기화 |
| Step 2 | CLI 뼈대 코드 생성 (cobra) |
| Step 3 | 설정 파일(config.json) 기능 |
| Step 4 | Jira API 연동 (이슈 조회) |
| Step 5 | PR URL 추출 기능 |

---

### [44] Go 설치 확인

실습 전에 Go가 설치되어 있는지 확인합니다 (Windows 11).

✅ PowerShell에서 확인하세요:

```powershell
go version
```

`go version go1.22.x windows/amd64` 처럼 버전 정보가 나오면 설치가 완료된 것입니다.

❌ **설치 안 됐다면?** Copilot Chat에 아래 프롬프트를 붙여넣으세요:

```
내 운영체제는 Windows 11이야.
Go 1.22 이상을 설치하는 방법을
단계별로 알려줘.
```

🔗 **또는 직접 설치:**
1. https://go.dev/dl/ 접속
2. Windows용 .msi 파일 다운로드
3. 설치 마법사 실행 (기본 설정 OK)
4. PowerShell 재시작 후 `go version` 확인

⚠️ Go 설치 후 반드시 PowerShell을 재시작하세요. 새 터미널에서 `go version`이 동작해야 합니다.

---

### [45] Step 1: 프로젝트 폴더 만들기 + 초기화

① PowerShell에서 폴더 만들기:

```powershell
mkdir reqcheck
cd reqcheck
```

② Copilot Chat에 아래 프롬프트를 붙여넣으세요:

> 📋 **전체 프롬프트: `prompt_1.md` 참조**

```
Go 언어로 reqcheck 라는 CLI 도구 프로젝트를 시작하려고 해.
현재 빈 폴더(reqcheck/)에서 시작해.
cobra 라이브러리를 사용하는 Go 프로젝트 초기화 명령어를
순서대로 알려줘. (go mod init 부터 시작)
모듈 이름은 github.com/yourorg/reqcheck 로 해줘.
실행 환경은 Windows 11, PowerShell이야.
```

💡 Copilot이 알려준 명령어를 PowerShell에서 차례대로 실행하세요. `go mod init` → `go get` 순서입니다.

---

### [46] Copilot 결과 실행 + 폴더 구조 생성

① PowerShell에서 실행하세요:

```powershell
go mod init github.com/yourorg/reqcheck
go get github.com/spf13/cobra@latest
```

→ `go.mod`, `go.sum` 파일이 생기면 성공입니다.

② Copilot Chat에 붙여넣으세요:

```
reqcheck 프로젝트의 폴더 구조를 만들어줘.
cobra 기반 CLI이고,
내부 패키지는 internal/ 하위에 둘 예정이야.
Windows 11 PowerShell에서 실행할
폴더 생성 명령어도 함께 알려줘.
```

📁 **예상 프로젝트 구조:**

```
reqcheck/
├── main.go              ← 진입점
├── cmd/                 ← CLI 커맨드들
│   ├── root.go
│   ├── init.go
│   ├── jira.go
│   ├── pr.go
│   └── check.go
├── internal/            ← 내부 패키지
│   ├── config/          ← 설정 관리
│   ├── jira/            ← Jira API
│   ├── github/          ← GitHub API
│   ├── models/          ← AI 모델
│   └── report/          ← 리포트 생성
└── go.mod
```

---

### [47] Step 2: CLI 뼈대 코드 생성 — 프롬프트

📋 Copilot Chat에 아래 프롬프트를 붙여넣으세요:

```
Go cobra 기반으로 reqcheck CLI의 main.go와 cmd/root.go 파일을 만들어줘.

subcommand는 다음 4가지야:
- init    : 설정 파일 생성
- jira    : Jira 이슈 조회
- pr      : PR diff 가져오기
- check   : 전체 분석 실행

각 subcommand는 지금 "해당 기능은 아직 구현 중입니다."라고
출력하는 것으로 임시 구현해줘.

요구사항:
- 에러는 fmt.Fprintf(os.Stderr, ...) 로 출력
- 빌드 후 .\reqcheck.exe --help 실행 시 Usage, Available Commands가 나와야 함
```

🔧 **4개의 서브커맨드가 하는 역할:**

| 커맨드 | 역할 |
|--------|------|
| `init` | Jira/GitHub 연결 정보를 설정 파일에 저장 |
| `jira` | Jira에서 이슈 정보를 가져와 출력 |
| `pr` | GitHub에서 PR의 변경 코드(diff)를 가져옴 |
| `check` | Jira 이슈 + PR diff를 AI로 분석해서 리포트 생성 |

---

### [48] Step 2: CLI 뼈대 코드 저장 + 빌드 확인

① Copilot이 만든 코드를 저장하세요:

- `main.go` → 프로젝트 루트에 저장 (cobra의 Execute() 호출하는 진입점)
- `cmd\root.go` → cmd 폴더 안에 저장 (rootCmd + 4개 서브커맨드 정의)

② PowerShell에서 빌드 + 테스트:

```powershell
go build -o reqcheck.exe .
.\reqcheck.exe --help
```

✅ 이런 화면이 나오면 성공!

```
Usage:
  reqcheck [command]

Available Commands:
  check       전체 분석 실행
  completion  Generate the autocompletion script
  help        Help about any command
  init        설정 파일 생성
  jira        Jira 이슈 조회
  pr          PR diff 가져오기
```

💡 빌드 에러가 나면 에러 메시지를 Copilot Chat에 붙여넣어 도움을 요청하세요.

---

### [49] Step 3: 설정 파일(config.json) 기능 만들기

📋 Copilot Chat에 아래 프롬프트를 붙여넣으세요:

> 📋 **전체 프롬프트: `prompt_1.md` 참조**

```
Go로 reqcheck의 설정 파일을 관리하는 코드를 만들어줘.

파일 1: internal/config/config.go

Config 구조체:
{
  "jiraBaseUrl":   "https://yourorg.atlassian.net",
  "jiraEmail":     "user@example.com",
  "jiraApiToken":  "발급받은API토큰",
  "githubPat":     "ghp_...",
  "modelId":       "openai/gpt-4.1"
}

함수:
- Load() (*Config, error)
- Save(cfg *Config) error
```

---

### [50] config.json 구조 확인하기

① PowerShell에서 실행하세요:

```powershell
# 빌드
go build -o reqcheck.exe .

# init 실행 (대화형으로 정보 입력)
.\reqcheck.exe init
```

② 저장된 파일 확인:

```powershell
# Windows PowerShell에서 확인
Get-Content $env:USERPROFILE\.reqcheck\config.json
```

✅ 이런 내용이 보이면 성공!

```json
{
  "jiraBaseUrl": "https://yourorg.atlassian.net",
  "jiraEmail": "you@example.com",
  "jiraApiToken": "발급받은토큰...",
  "githubPat": "ghp_...",
  "modelId": "openai/gpt-4.1"
}
```

📖 **각 항목 설명:**

| 항목 | 설명 |
|------|------|
| `jiraBaseUrl` | Jira 사이트 주소 (조직별로 다름) |
| `jiraEmail` | Jira 로그인 이메일 |
| `jiraApiToken` | Jira API 토큰 (2교시에 발급) |
| `githubPat` | GitHub Personal Access Token |
| `modelId` | 사용할 AI 모델 (기본: openai/gpt-4.1) |

⚠️ 토큰이 포함된 config.json은 절대 git에 올리지 마세요! `.gitignore`에 추가 필수!

---

### [51-1] Step 4: Jira API 연동 — 어떻게 동작하나요?

Jira Cloud REST API로 이슈 정보를 가져오는 원리를 알아봅니다.

🌐 **Jira API 이슈 조회 방식:**

```
GET https://{jiraBaseUrl}/rest/api/3/issue/{key}
    ?fields=summary,description,comment
```

- **인증:** Basic Auth → 이메일:API토큰을 base64로 인코딩 → `Authorization: Basic {base64값}`
- **헤더:** `Accept: application/json`

🔄 **데이터 흐름:**

1. config.json에서 연결 정보 읽기 — `Load()` 함수로 URL, 이메일, 토큰 가져옴
2. Jira API에 HTTP 요청 보내기 — GET 요청 + Basic Auth 인증
3. JSON 응답을 Go 구조체로 변환 — JiraIssue 구조체에 파싱
4. 에러 상황 처리 — 401, 403, 404 등 상태별 메시지

📝 **알아두세요:** Jira의 description은 일반 텍스트가 아닙니다!
Jira Cloud는 **ADF(Atlassian Document Format)**라는 JSON 구조로 텍스트를 저장합니다.
그래서 일반 텍스트를 추출하는 함수(`ExtractText`)가 별도로 필요합니다.
이 부분도 Copilot이 만들어줄 거예요!

---

### [51-2] Step 4: Jira API 연동 — 프롬프트 (1/2)

📋 Copilot Chat에 아래 프롬프트를 붙여넣으세요 (types.go + client.go):

> 📋 **전체 프롬프트: `prompt_2.md` 참조**

```
Go로 Jira Cloud REST API에서 이슈 정보를 가져오는 코드를
internal/jira/ 폴더에 만들어줘.

[파일 1] internal/jira/types.go
아래 JSON 응답을 파싱하는 Go 구조체를 정의해줘:
{
  "key": "JIRA-123",
  "fields": {
    "summary": "이슈 제목",
    "description": { ... },   <- Atlassian Document Format (ADF)
    "comment": {
      "comments": [
        {
          "body": { ... },    <- ADF 형식
          "author": { "displayName": "홍길동" },
          ...
        }
      ]
    }
  }
}

[파일 2] internal/jira/client.go
인증: Basic Auth (email:apiToken을 base64 인코딩)
함수: GetIssue(cfg Config, key string) 반환 타입 정의도 포함
```

💾 **저장:** `internal/jira/types.go`, `internal/jira/client.go`

💡 저장 후 `go build ./...` 로 빌드가 되는지 확인하세요.

---

### [52] Step 4: Jira API 연동 — 프롬프트 (2/2)

📋 **ADF 텍스트 추출 함수** — Copilot Chat에 붙여넣으세요:

```
Go로 Jira ADF 문서에서 텍스트를 추출하는
함수를 internal/jira/adf.go 에 만들어줘.

함수: ExtractText(doc interface{}) string

- nil이면 빈 문자열
- map을 재귀적으로 순회
- type "text" → text 필드 값 수집
- type "paragraph" → 줄바꿈 추가
- type "hardBreak" → 줄바꿈 추가

테스트도 함께 만들어줘
(internal/jira/adf_test.go)
```

📋 **jira get 커맨드 연결** — Copilot Chat에 붙여넣으세요:

```
reqcheck jira get JIRA-123 을 실행했을 때
Jira 이슈의 summary와 description을
출력하는 cmd/jira.go 를 만들어줘.

config는 internal/config/config.go 의
Load()로 읽어.

출력 형식:
=== JIRA-123 ===
제목: 이슈 제목
설명: (description 텍스트, 최대 300자)

에러는 stderr에 출력하고 os.Exit(1)
```

✅ 빌드 + 테스트 확인 (PowerShell):

```powershell
go build ./...                          # 전체 빌드 확인
go test ./internal/jira/...            # ADF 테스트 실행
```

💡 types.go, client.go, adf.go, cmd/jira.go — 총 4개 파일이 생성됩니다. 하나씩 저장하세요.

---

### [53] Step 5: PR URL 추출 기능

Jira 이슈의 설명/댓글에서 GitHub PR 링크를 자동으로 찾습니다.

📋 Copilot Chat에 아래 프롬프트를 붙여넣으세요:

> 📋 **전체 프롬프트: `prompt_2.md` 참조**

```
Go로 두 가지를 만들어줘.

[1] internal/jira/extractor.go

함수: ExtractPRURLs(issue *JiraIssue) []string

동작:
- issue.Fields.Description 에서 텍스트 추출 (ExtractText 사용)
- issue.Fields.Comment.Comments 의 모든 댓글에서 텍스트 추출
- 추출한 텍스트에서 GitHub PR URL 찾기
- 찾을 패턴: https://github.com/ 으로 시작하는 .../pull/숫자 URL
- 중복 제거
- 마지막 URL이 가장 앞에 오도록 정렬 (최신 PR 우선)
```

✅ 빌드 + 실행 확인:

```powershell
go build -o reqcheck.exe .
.\reqcheck.exe jira get TEST-1
```

💾 **저장:** `internal/jira/extractor.go`

---

### [54] 트러블슈팅: Jira 401 에러

가장 흔한 에러! 아래 3가지를 확인하세요.

❌ **에러 메시지:** `401 Unauthorized` — Jira 인증 실패: 이메일과 API 토큰을 확인하세요

🔍 **확인할 3가지:**

- **▸ 이메일 주소가 정확한가?**
  Jira 로그인할 때 쓰는 이메일과 동일해야 합니다. 회사 이메일 vs 개인 이메일 혼동 주의!

- **▸ API 토큰에 공백이 없는가?**
  토큰을 복사할 때 앞뒤 공백이 포함될 수 있습니다. config.json을 열어서 직접 확인하세요.

- **▸ Jira URL이 `https://`로 시작하는가?**
  `http://`가 아닌 `https://` 여야 합니다. URL 끝에 `/` 가 없어야 합니다.

🤖 Copilot에게 도움 요청하기:

```
reqcheck jira get 실행 시 401 에러가 났어.
에러 메시지: Jira 인증 실패

config.json 내용:
{
  "jiraBaseUrl": "https://myorg.atlassian.net",
  "jiraEmail": "me@company.com",
  "jiraApiToken": "토큰값..."
}

Jira Cloud Basic Auth 인증 코드를 검토해줘.
가능한 원인 3가지와 해결 방법을 알려줘.
```

💡 에러 메시지를 통째로 복사해서 Copilot에 붙여넣는 것이 직접 원인을 찾는 것보다 훨씬 빠릅니다!

⚠️ config.json의 실제 토큰을 Copilot Chat에 붙여넣지 마세요! `토큰값...` 처럼 가려서 넣으세요.

---

### [55] 4교시 체크포인트 ✅

아래 4개 명령어가 모두 동작하면 4교시 완료입니다!

**① 빌드:**
```powershell
go build -o reqcheck.exe .
```
→ 빌드 성공 (에러 없이 reqcheck.exe 파일 생성). 전체 코드가 문법 오류 없이 컴파일되는지 확인.

**② 도움말:**
```powershell
.\reqcheck.exe --help
```
→ 도움말 출력 (4개 서브커맨드 목록 표시). init, jira, pr, check 커맨드가 모두 보여야 합니다.

**③ 설정 초기화:**
```powershell
.\reqcheck.exe init
```
→ 대화형으로 설정 입력 → config.json 생성. 토큰 입력 시 화면에 보이지 않으면 정상입니다.

**④ 이슈 조회:**
```powershell
.\reqcheck.exe jira get TEST-1
```
→ Jira 이슈 정보 + PR URL 출력. 401 에러가 나면 이전 슬라이드의 트러블슈팅 참조.

> ➡️ 다음 시간 (5교시): GitHub MCP로 PR diff 가져오기
> GitHub에서 PR의 변경 코드를 가져와서, AI 분석의 재료를 준비합니다.

---

### [부록] 자주 하는 실수 & 해결법

실습 중 자주 발생하는 문제와 해결 방법을 미리 알아둡니다.

📁 **go build 에러: package not found**
→ `go.mod` 파일이 있는 폴더에서 실행하고 있는지 확인하세요. `cd reqcheck` 으로 프로젝트 루트에서 실행해야 합니다.

📦 **Copilot이 만든 코드에 import 누락**
→ Copilot이 import 문을 빠뜨리는 경우가 있습니다. 에러 메시지를 Copilot에 붙여넣고 "import를 수정해줘"라고 요청하세요.

🖥️ **PowerShell에서 `./reqcheck` 실행 안 됨**
→ Windows에서는 `.\reqcheck.exe` 로 실행하세요. `go build -o reqcheck.exe .` 로 빌드해야 합니다.

📂 **config.json 경로를 찾지 못함**
→ Windows에서 `~` 경로는 `$env:USERPROFILE` 입니다. `C:\Users\사용자이름\.reqcheck\config.json` 을 확인하세요.

💡 에러가 나면 당황하지 말고, 에러 메시지를 Copilot Chat에 그대로 붙여넣으세요. 대부분 해결됩니다!

---
