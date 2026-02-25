# Step 3: GitHub MCP — PR diff 가져오기

> **사용 방법:** 아래 프롬프트들을 Copilot Chat에 순서대로 복사해서 붙여넣으세요.
>
> 🖥️ **실습 환경:** Windows 11 | PowerShell | VS Code

---

## 사전 준비: GitHub MCP Server 설치

GitHub MCP Server는 바이너리 파일 하나만 다운로드하면 바로 사용할 수 있어요!

**설치 방법:**

1. https://github.com/github/github-mcp-server/releases 접속
2. 최신 릴리즈에서 Windows AMD64 바이너리 다운로드
3. 파일 이름을 `github-mcp-server.exe` 로 변경
4. 프로젝트 폴더(`reqcheck\`)에 배치

> 💡 **또는** `$env:GOPATH\bin` 폴더에 넣으면 어디서든 실행할 수 있어요!

잘 모르겠다면 Copilot Chat에 붙여넣으세요:
```
Windows 11에서 GitHub MCP Server
(github/github-mcp-server)를 설치하는 방법을 알려줘.
GitHub Releases에서 Windows용 바이너리를
다운로드하는 PowerShell 명령어로 해줘.
```

**설치 확인:**
```powershell
.\github-mcp-server.exe --help
```
도움말이 출력되면 설치 성공!

**GitHub MCP Server 실행 테스트:**
```powershell
# PowerShell에서 실행
$env:GITHUB_PERSONAL_ACCESS_TOKEN = "ghp_여기에_본인_PAT_입력"

# MCP Server 실행 (stdio 모드)
.\github-mcp-server.exe stdio
```
서버가 시작되면 입력 대기 상태가 됩니다. `Ctrl+C`로 종료하세요.

---

## 3-A. PR URL 파서

**Copilot Chat에 붙여넣기:**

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

**저장:** `internal\github\urlparser.go`, `internal\github\urlparser_test.go`

**확인:**
```powershell
go test ./internal/github/...
```

---

## 3-B. diff 캐시 기능

**Copilot Chat에 붙여넣기:**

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

**저장:** `internal\github\cache.go`

---

## 3-C. GitHub MCP 클라이언트 (핵심!)

**배경지식:**
GitHub MCP Server는 바이너리로 실행되며,
stdin/stdout으로 JSON-RPC 2.0 형식의 메시지를 주고받습니다.

**Copilot Chat에 붙여넣기:**

```
Go로 GitHub MCP Server와 통신하는 클라이언트를
internal/github/mcp.go 에 만들어줘.

MCP Server 실행 방법:
github-mcp-server.exe stdio
(GITHUB_PERSONAL_ACCESS_TOKEN 환경변수 필요)

통신 방식: JSON-RPC 2.0 over stdin/stdout

[1] MCPClient 구조체
- cmd: *exec.Cmd (MCP 서버 프로세스)
- stdin: io.WriteCloser
- stdout: *bufio.Reader
- nextID: int (요청 ID 자동 증가)

[2] 초기화: NewMCPClient(pat string) (*MCPClient, error)
- exec.Command("github-mcp-server", "stdio") 실행
  (Windows에서는 .exe 확장자 자동 처리됨)
  바이너리가 PATH에 없으면
  exec.Command(".\\github-mcp-server.exe", "stdio") 사용
- GITHUB_PERSONAL_ACCESS_TOKEN 환경변수 설정
- initialize 요청 전송:
  {"jsonrpc":"2.0","method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{}},"id":1}
- 응답 수신 대기

[3] 도구 목록 확인: ListTools() ([]string, error)
- 요청: {"jsonrpc":"2.0","method":"tools/list","id":2}
- 응답에서 tools[].name 목록 반환

[4] PR diff 가져오기: GetPRDiff(owner, repo string, pullNumber int) (string, error)
- 요청:
  {
    "jsonrpc": "2.0",
    "method": "tools/call",
    "params": {
      "name": "get_pull_request_diff",
      "arguments": {
        "owner": "...", "repo": "...", "pullNumber": 42
      }
    },
    "id": 3
  }
- 응답의 content[0].text 반환

[5] 종료: Close() error
- MCP 서버 프로세스 종료

[6] Fixture 모드
- 환경변수 REQCHECK_FIXTURE=1 이면 MCP Server 실행 없이
  fixtures\pr_diff.patch 파일 내용 반환
  (파일 없으면 샘플 diff 문자열 반환)

에러 처리:
- JSON-RPC error 응답이면 error 반환
- 30초 타임아웃 (context.WithTimeout)
```

**저장:** `internal\github\mcp.go`

**확인:**
```powershell
go build ./...
```

---

## 3-D. pr 커맨드 연결

**Copilot Chat에 붙여넣기:**

```
reqcheck pr diff <URL> 커맨드를 구현하는 cmd/pr.go 를 만들어줘.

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

파일 수와 라인 수는 diff 텍스트를 파싱해서 계산해줘:
- "diff --git" 문자열 개수 = 파일 수
- "+" 로 시작하는 줄 = 추가 라인 ("+++ " 제외)
- "-" 로 시작하는 줄 = 삭제 라인 ("--- " 제외)

GitHub PAT는 config.json 에서 읽어와.
에러 시 stderr + os.Exit(1)
```

**저장:** `cmd\pr.go`

**확인:**
```powershell
go build -o reqcheck.exe .
# fixture 모드 테스트 (MCP Server 바이너리 없이)
$env:REQCHECK_FIXTURE = "1"
.\reqcheck.exe pr diff https://github.com/org/repo/pull/42

# 실제 테스트 (GitHub MCP Server 바이너리 + PAT 필요)
Remove-Item Env:\REQCHECK_FIXTURE
.\reqcheck.exe pr diff https://github.com/{your-org}/{your-repo}/pull/{number}
```

---

## 3-E. Fixture 모드 추가

MCP Server 없이도 개발과 테스트를 할 수 있도록 Fixture 모드를 추가합니다.

**Copilot Chat에 붙여넣기:**

```
REQCHECK_FIXTURE=1 환경변수가 설정되어 있을 때
fixtures\pr_diff.patch 파일을 읽어서 반환하는
fixture 모드를 MCP 클라이언트에 추가해줘.

조건:
- 환경변수 REQCHECK_FIXTURE가 "1"이면
  fixture 모드 활성화
- fixtures\pr_diff.patch 파일이 있으면
  그 내용 반환
- 파일이 없으면 간단한 샘플 diff 문자열 반환
- MCP Server를 전혀 실행하지 않음
- NewMCPClient 함수 내부에서 분기 처리
```

**확인:**
```powershell
$env:REQCHECK_FIXTURE = "1"
.\reqcheck.exe pr diff https://github.com/org/repo/pull/42
```

> 💡 Fixture 모드는 실제 API 없이 전체 흐름을 테스트할 때 유용해요!

---

## 이 단계 완료 기준

- [ ] `go build -o reqcheck.exe .` 성공
- [ ] `go test ./internal/github/...` 테스트 통과
- [ ] `$env:REQCHECK_FIXTURE = "1"; .\reqcheck.exe pr diff <URL>` 동작
- [ ] diff 파일이 `.reqcheck_cache\` 에 저장됨
- [ ] 두 번째 실행 시 캐시에서 읽어옴
