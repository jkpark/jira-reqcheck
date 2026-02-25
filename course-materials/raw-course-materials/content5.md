# 실습 5교시 — GitHub MCP로 PR diff 가져오기

> **실습 원칙:** 아래 프롬프트를 Copilot Chat에 복사해서 붙여넣으세요. 코드를 직접 타이핑하지 않습니다.
> **실습 환경:** Windows 11 / PowerShell

---

## 실습 5교시 (슬라이드 56–71)

---

### [56] 이번 교시 목표

이번 교시가 끝나면 이게 됩니다:

```powershell
PS> .\reqcheck.exe pr diff https://github.com/org/repo/pull/42

✅ diff 가져오기 성공
변경 파일: 3개
추가 라인: 47줄 / 삭제 라인: 12줄
저장 위치: .reqcheck_cache\pr-42.diff
```

**이번 시간에 배울 내용:**

- GitHub MCP 서버란 무엇인지 이해하기
- Docker로 MCP 서버를 실행하고 연결하는 방법
- PR URL 파싱 & diff 캐시 기능 구현
- MCP 클라이언트로 PR diff를 자동 수집하기

---

### [57] GitHub MCP 연동 방식

MCP(Model Context Protocol)는 AI 도구가 외부 서비스와 통신하는 표준 프로토콜이에요.
GitHub MCP 서버를 사용하면 PR 정보를 프로그래밍 방식으로 가져올 수 있습니다.

| 방식 | 특징 | 오늘 실습 |
|------|------|-----------|
| VS Code Agent 연동 | Copilot Chat에서 바로 사용, 설정만 하면 되어서 간편 | 데모 용도 |
| 코드에서 직접 호출 | CLI에서 자동화 가능, Docker로 MCP 서버 실행 | **오늘 실습 방식** |

코드에서 MCP를 사용하려면 **Docker로 MCP 서버를 실행**합니다.

---

### [58] Docker 설치 확인

PowerShell에서 아래 명령어를 실행하세요:

```powershell
docker --version
docker pull ghcr.io/github/github-mcp-server
```

Docker Desktop이 설치 안 됐다면 Copilot Chat에 물어보세요:

```
내 운영체제는 Windows 11이야.
Docker Desktop 설치 방법을 단계별로 알려줘.
```

> ⚠️ Docker Desktop은 설치 후 재부팅이 필요할 수 있습니다. WSL2도 함께 설치하세요.

---

### [59] GitHub MCP 서버 테스트

GitHub PAT를 환경변수로 설정하고 MCP 서버를 실행해보세요:

```powershell
# PowerShell에서 실행
$env:GITHUB_TOKEN = "ghp_여기에_본인_PAT_입력"

docker run -i --rm `
  -e GITHUB_PERSONAL_ACCESS_TOKEN=$env:GITHUB_TOKEN `
  ghcr.io/github/github-mcp-server
```

서버가 시작되면 JSON 메시지가 출력됩니다. `Ctrl+C`로 종료하세요.

> 💡 **GitHub PAT 발급 방법:**
> GitHub → Settings → Developer Settings → Personal access tokens → Generate new token
> 필요 권한: repo (Full control of private repositories)

---

### [60] Step 6: PR URL 파서 만들기

PR URL에서 owner, repo, 번호를 추출하는 함수가 필요합니다.

Copilot Chat에 붙여넣으세요:

```
Go로 GitHub PR URL을 파싱하는 함수를
internal/github/urlparser.go 에 만들어줘.

함수: ParsePRURL(rawURL string) (owner, repo string, pullNumber int, err error)

처리 규칙:
- 입력: "https://github.com/myorg/myrepo/pull/42"
- 출력: owner="myorg", repo="myrepo", pullNumber=42
- 잘못된 URL이면 에러 반환
- github.com 도메인이 아니면 에러 반환
- /pull/ 경로가 없으면 에러 반환

테스트 파일(internal/github/urlparser_test.go)도 만들어줘:
- 정상 URL 파싱 테스트
- 잘못된 URL 에러 테스트 (도메인 다른 경우, pull 없는 경우)
```

저장 후 테스트:

```powershell
go test ./internal/github/...
```

---

### [61] diff 캐시 기능 만들기

같은 PR을 여러 번 조회하면 느리고 API 호출이 낭비됩니다. 캐시를 만들어요!

Copilot Chat에 붙여넣으세요:

```
Go로 PR diff 결과를 로컬 파일에 캐시하는 기능을
internal/github/cache.go 에 만들어줘.

기능:
- 캐시 디렉토리: 현재 폴더\.reqcheck_cache\
- 파일 이름: pr-{pullNumber}.diff
- GetCached(pullNumber int) (string, bool)
  - 캐시 파일이 없으면 ("", false) 반환
  - 파일 수정 시간이 1시간 이상 지났으면 ("", false) 반환
  - 정상이면 (내용, true) 반환
- SaveCache(pullNumber int, diff string) error
  - 디렉토리 없으면 자동 생성
  - 파일로 저장 (권한: 0644)
```

저장 후 빌드 확인:

```powershell
go build ./...
```

---

### [62] MCP 클라이언트 이해하기

MCP 클라이언트는 Docker로 실행된 GitHub MCP 서버와
stdin/stdout을 통해 JSON-RPC 2.0 형식으로 통신합니다.

**MCP 통신 흐름:**

| 단계 | 설명 |
|------|------|
| ① Docker 시작 | `docker run -i --rm ... ghcr.io/github/github-mcp-server` |
| ② initialize 요청 | `{"jsonrpc":"2.0","method":"initialize","params":{...},"id":1}` |
| ③ tools/list 확인 | 사용 가능한 도구 목록을 받아옴 (get_pull_request_diff 등) |
| ④ tools/call 호출 | 원하는 도구를 호출하여 PR diff 등 데이터를 가져옴 |
| ⑤ 종료 | Docker 프로세스 종료 |

> 💡 이 과정을 Go 코드로 자동화하는 MCP 클라이언트를 만들 거예요!

---

### [63] Step 6: MCP 클라이언트 코드 생성 (1/2)

Copilot Chat에 붙여넣으세요:

```
Go로 GitHub MCP 서버와 통신하는 클라이언트를
internal/github/mcp.go 에 만들어줘.

MCP 서버 실행 명령:
docker run -i --rm -e GITHUB_PERSONAL_ACCESS_TOKEN=<PAT>
  ghcr.io/github/github-mcp-server

통신 방식: JSON-RPC 2.0 over stdin/stdout

[1] MCPClient 구조체
- cmd: *exec.Cmd (docker 프로세스)
- stdin: io.WriteCloser
- stdout: *bufio.Reader
- nextID: int (요청 ID 자동 증가)

[2] 초기화: NewMCPClient(pat string) (*MCPClient, error)
- docker 프로세스 시작
- initialize 요청 전송:
  {"jsonrpc":"2.0","method":"initialize",
   "params":{"protocolVersion":"2024-11-05","capabilities":{}},"id":1}
- 응답 수신 대기
```

---

### [64] Step 6: MCP 클라이언트 코드 생성 (2/2)

위 프롬프트에 이어서 아래 내용도 포함하세요:

```
[3] 도구 목록 확인: ListTools() ([]string, error)
- 요청: {"jsonrpc":"2.0","method":"tools/list","id":2}
- 응답에서 tools[].name 목록 반환

[4] PR diff 가져오기:
GetPRDiff(owner, repo string, pullNumber int) (string, error)
- method: "tools/call"
- params.name: "get_pull_request_diff"
- params.arguments: {"owner":"...", "repo":"...", "pullNumber":42}
- 응답의 content[0].text 반환

[5] 종료: Close() error — docker 프로세스 종료

[6] Fixture 모드
- 환경변수 REQCHECK_FIXTURE=1 이면 docker 실행 없이
  fixtures\pr_diff.patch 파일 내용 반환
  (파일 없으면 샘플 diff 문자열 반환)

에러 처리:
- JSON-RPC error 응답이면 error 반환
- 30초 타임아웃 (context.WithTimeout)
```

저장 후 빌드 확인:

```powershell
go build ./...
```

---

### [65] Step 7: pr diff 커맨드 연결 (1/2)

Copilot Chat에 붙여넣으세요:

```
reqcheck pr diff <URL> 커맨드를 구현하는
cmd/pr.go 를 만들어줘.

흐름:
1. 인자로 받은 URL을 ParsePRURL 로 파싱
2. GetCached 로 캐시 확인
3. 캐시 없으면 NewMCPClient → GetPRDiff 호출
4. SaveCache 로 캐시 저장
5. 아래 형식으로 출력:

✅ PR diff 가져오기 성공
PR: https://github.com/org/repo/pull/42
변경 파일: 3개
추가 라인: 47줄 / 삭제 라인: 12줄
캐시 저장: .reqcheck_cache\pr-42.diff
```

---

### [66] Step 7: pr diff 커맨드 연결 (2/2)

위 프롬프트에 이어서 아래 내용도 포함하세요:

```
파일 수와 라인 수는 diff 텍스트를 파싱해서 계산해줘:
- "diff --git" 문자열 개수 = 파일 수
- "+" 로 시작하는 줄 = 추가 라인 ("+++ " 제외)
- "-" 로 시작하는 줄 = 삭제 라인 ("--- " 제외)

GitHub PAT는 config.json 에서 읽어와.
에러 시 stderr + os.Exit(1)
```

저장 후 빌드 & 테스트:

```powershell
# 빌드
go build -o reqcheck.exe .

# fixture 모드 테스트 (Docker 없이)
$env:REQCHECK_FIXTURE = "1"
.\reqcheck.exe pr diff https://github.com/org/repo/pull/42
```

---

### [67] 트러블슈팅: Docker 없는 환경

**Docker가 없거나 실행이 안 되는 경우:**

Fixture 모드를 사용하면 Docker 없이도 테스트할 수 있어요:

```powershell
# PowerShell에서 Fixture 모드 설정
$env:REQCHECK_FIXTURE = "1"

# 이제 Docker 없이 테스트 가능
.\reqcheck.exe pr diff https://github.com/org/repo/pull/42
```

**Docker 연결 오류가 발생하는 경우:**

1. Docker Desktop이 실행 중인지 확인 (시스템 트레이 아이콘)
2. WSL2가 정상 설치됐는지 확인: `wsl --status`
3. `docker run hello-world` 로 Docker 동작 테스트
4. 그래도 안 되면 Copilot Chat에 에러 메시지를 붙여넣고 도움 요청

---

### [68] Fixture 모드 추가하기

Docker 없이도 개발/테스트를 진행할 수 있도록
MCP 클라이언트에 Fixture 모드를 추가합니다.

Copilot Chat에 붙여넣으세요:

```
REQCHECK_FIXTURE=1 환경변수가 설정되어 있을 때
fixtures\pr_diff.patch 파일을 읽어서 반환하는
fixture 모드를 MCP 클라이언트에 추가해줘.

조건:
- 환경변수 REQCHECK_FIXTURE가 "1"이면 fixture 모드 활성화
- fixtures\pr_diff.patch 파일이 있으면 그 내용 반환
- 파일이 없으면 간단한 샘플 diff 문자열 반환
- Docker를 전혀 실행하지 않음
- NewMCPClient 함수 내부에서 분기 처리
```

PowerShell에서 fixture 모드 테스트:

```powershell
$env:REQCHECK_FIXTURE = "1"
.\reqcheck.exe pr diff https://github.com/org/repo/pull/42
```

---

### [69] 5교시 체크포인트

아래 명령어가 모두 동작하면 5교시 완료입니다!

```powershell
# 빌드 성공
go build -o reqcheck.exe .

# URL 파서 테스트 통과
go test ./internal/github/...

# Fixture 모드 설정
$env:REQCHECK_FIXTURE = "1"

# diff 가져오기 + 캐시 저장
.\reqcheck.exe pr diff https://github.com/org/repo/pull/42
```

> ✅ `.reqcheck_cache\` 폴더에 `pr-42.diff` 파일이 저장되어 있으면 완벽!

> 다음 교시: GitHub Models로 AI 분석 + 리포트 생성

---
