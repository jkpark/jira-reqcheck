# Step 1: 프로젝트 초기화 + CLI 뼈대 + 설정 파일

> **사용 방법:** 아래 프롬프트들을 Copilot Chat에 순서대로 복사해서 붙여넣으세요.
> 생성된 코드를 각 파일에 저장한 후 다음 프롬프트로 넘어가세요.
>
> 🖥️ **실습 환경:** Windows 11 | PowerShell | VS Code

---

## 1-A. 프로젝트 구조 + 초기화 명령어

**터미널에서 먼저 실행하세요:**
```powershell
mkdir reqcheck
cd reqcheck
```

**그 다음 Copilot Chat에 붙여넣기:**

```
Go 언어로 reqcheck 라는 CLI 도구 프로젝트를 시작하려고 해.

아래 조건을 만족하는 프로젝트 구조와 초기화 명령어를 알려줘:

조건:
- 모듈 이름: github.com/yourorg/reqcheck
- CLI 라이브러리: github.com/spf13/cobra
- Go 버전: 1.22 이상
- 실행 환경: Windows 11, PowerShell

원하는 폴더 구조:
reqcheck/
├── main.go
├── cmd/
│   ├── root.go
│   ├── init.go
│   ├── jira.go
│   ├── pr.go
│   └── check.go
├── internal/
│   ├── config/
│   │   └── config.go
│   ├── jira/
│   ├── github/
│   ├── models/
│   └── report/
└── go.mod

터미널에서 실행할 명령어를 순서대로 알려줘.
(go mod init 부터 폴더 생성, 라이브러리 설치까지)
Windows 11 PowerShell 기준으로 알려줘.
```

**저장:** 알려준 명령어를 터미널에서 실행하세요.

---

## 1-B. main.go + root.go 생성

**Copilot Chat에 붙여넣기:**

```
Go cobra 라이브러리를 사용해서
reqcheck CLI의 진입점 코드를 만들어줘.

파일 1: main.go
- cobra의 Execute() 함수를 호출하는 진입점

파일 2: cmd/root.go
- rootCmd 정의
- subcommand: init, jira, pr, check
- 각 subcommand는 지금 "해당 기능은 아직 구현 중입니다."를 출력

요구사항:
- 언어: Go
- 에러는 fmt.Fprintf(os.Stderr, ...) 로 출력
- 빌드 후 .\reqcheck.exe --help 실행 시
  Usage, Available Commands가 나와야 함
```

**저장:** 각 파일을 해당 경로에 저장하세요.

**확인:**
```powershell
go build -o reqcheck.exe .
.\reqcheck.exe --help
```

---

## 1-C. config.go + init 커맨드 생성

**Copilot Chat에 붙여넣기:**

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
  - 읽기 경로: $env:USERPROFILE\.reqcheck\config.json
  - 파일 없으면 에러 반환 (메시지: "reqcheck init 을 먼저 실행하세요")
- Save(cfg *Config) error
  - 저장 경로: $env:USERPROFILE\.reqcheck\config.json
  - 디렉토리 없으면 자동 생성
  - 파일 권한: 0600 (본인만 읽기 가능)

파일 2: cmd/init.go
- reqcheck init 커맨드 구현
- 아래 항목을 순서대로 대화형 입력 받기:
  1. Jira Base URL (예: https://yourorg.atlassian.net)
  2. Jira 이메일
  3. Jira API 토큰 (입력 시 화면에 표시 안 됨)
  4. GitHub PAT (입력 시 화면에 표시 안 됨)
  5. 모델 ID (기본값: openai/gpt-4.1, 엔터 치면 기본값 사용)
- 입력 후 $env:USERPROFILE\.reqcheck\config.json 에 저장
- 완료 메시지: "설정이 저장되었습니다: $env:USERPROFILE\.reqcheck\config.json"

토큰 숨기기: golang.org/x/term 패키지의 ReadPassword 사용

주의사항:
- 토큰 값은 절대 터미널에 출력하지 않음
- 에러는 stderr에 출력
```

**설치 필요한 패키지:**
```powershell
go get golang.org/x/term@latest
```

**저장:** 각 파일을 해당 경로에 저장하세요.

**확인:**
```powershell
go build -o reqcheck.exe .
.\reqcheck.exe init
Get-Content $env:USERPROFILE\.reqcheck\config.json
```

config.json 파일에 입력한 값이 저장되어 있으면 성공!

---

## 이 단계 완료 기준

- [ ] `go build -o reqcheck.exe .` 성공
- [ ] `.\reqcheck.exe --help` 실행 시 4개 subcommand 목록 출력
- [ ] `.\reqcheck.exe init` 실행 시 대화형으로 입력 받음
- [ ] 입력 후 `$env:USERPROFILE\.reqcheck\config.json` 파일 생성됨
- [ ] API 토큰 입력 시 화면에 보이지 않음
