# Step 6: 테스트 + GitHub Actions CI/CD

> **사용 방법:** 아래 프롬프트들을 Copilot Chat에 순서대로 복사해서 붙여넣으세요.
> 이 단계가 끝나면 reqcheck가 CI/CD에서 자동으로 동작합니다!
>
> 🖥️ **실습 환경:** Windows 11 | PowerShell | VS Code

---

## 6-A. 패키지별 단위 테스트

**Copilot Chat에 붙여넣기:**

```
Go reqcheck 프로젝트 전체의 단위 테스트를 보강해줘.

현재 구조:
- internal\jira\adf.go: ADF 텍스트 추출
- internal\jira\extractor.go: PR URL 추출
- internal\github\urlparser.go: GitHub PR URL 파서
- internal\github\cache.go: diff 캐시
- internal\models\evaluator.go: AI 평가
- internal\report\writer.go: Markdown 리포트

[테스트 파일 목록] (없으면 만들고, 있으면 추가)

internal\jira\adf_test.go:
- TestExtractText_SimpleDoc: 단순 paragraph 추출
- TestExtractText_Nested: 중첩된 blockquote + paragraph 추출
- TestExtractText_Empty: nil 입력 → 빈 문자열 반환

internal\jira\extractor_test.go:
- TestExtractPRURLs_Single: 설명에 PR URL 1개
- TestExtractPRURLs_Multiple: 설명 + 댓글에 PR URL 여러 개
- TestExtractPRURLs_None: PR URL 없음 → 빈 슬라이스

internal\github\urlparser_test.go:
- TestParsePRURL_Valid: 정상 URL → owner/repo/number 파싱
- TestParsePRURL_InvalidFormat: 잘못된 URL → 에러
- TestParsePRURL_NotGitHub: GitHub 아닌 도메인 → 에러

internal\github\cache_test.go:
- TestCacheSaveLoad: 저장 후 로드 → 동일한 값
- TestCacheLoad_Missing: 없는 캐시 → 빈 문자열 반환 (에러 아님)

internal\report\writer_test.go:
- TestWrite_Pass: PASS 판정 리포트 생성 → ✅ 포함 확인
- TestWrite_Fail: FAIL 판정 리포트 생성 → ❌ 포함 확인
- TestWrite_EmptyGaps: Gaps 없으면 "미충족 항목" 섹션 없음

모든 테스트는 외부 API 없이 동작해야 해.
```

**확인:**
```powershell
go test ./... -v
```

---

## 6-B. GitHub Actions 워크플로

**Copilot Chat에 붙여넣기:**

```
reqcheck Go 프로젝트에 GitHub Actions 워크플로를 추가해줘.

파일 이름: .github/workflows/ci.yml

[워크플로 1] Test & Build
트리거: push, pull_request (main 브랜치)

jobs:
  test:
    runs-on: ubuntu-latest
    strategy:
      matrix:
        go-version: ['1.22', '1.23']
    steps:
      1. actions/checkout@v4
      2. actions/setup-go@v5 with go-version: ${{ matrix.go-version }}
      3. go mod download
      4. go vet ./...
      5. go test ./... -v -race -coverprofile=coverage.txt
      6. actions/upload-artifact 로 coverage.txt 업로드

  build:
    runs-on: ubuntu-latest
    needs: test
    steps:
      1. actions/checkout@v4
      2. actions/setup-go@v5
      3. 크로스 컴파일 (matrix 없이 순차):
         GOOS=linux GOARCH=amd64 go build -o dist/reqcheck-linux-amd64 .
         GOOS=darwin GOARCH=amd64 go build -o dist/reqcheck-darwin-amd64 .
         GOOS=darwin GOARCH=arm64 go build -o dist/reqcheck-darwin-arm64 .
         GOOS=windows GOARCH=amd64 go build -o dist/reqcheck-windows-amd64.exe .
      4. actions/upload-artifact 로 dist/ 업로드

[워크플로 2] reqcheck 자동 실행 (check.yml)
트리거: pull_request (opened, synchronize)
환경변수:
  REQCHECK_JIRA_URL: ${{ secrets.REQCHECK_JIRA_URL }}
  REQCHECK_JIRA_EMAIL: ${{ secrets.REQCHECK_JIRA_EMAIL }}
  REQCHECK_JIRA_TOKEN: ${{ secrets.REQCHECK_JIRA_TOKEN }}
  REQCHECK_GITHUB_PAT: ${{ secrets.REQCHECK_GITHUB_PAT }}

steps:
  1. actions/checkout@v4
  2. actions/setup-go@v5
  3. go build -o reqcheck .
  4. PR 제목에서 Jira 키 추출:
     JIRA_KEY=$(echo "${{ github.event.pull_request.title }}" | grep -oP '[A-Z]+-[0-9]+' | head -1)
  5. JIRA_KEY 없으면 "PR 제목에 Jira 키가 없습니다" 출력 후 종료 (실패 아님)
  6. ./reqcheck check $JIRA_KEY ${{ github.event.pull_request.html_url }} --output reqcheck-report.md
  7. actions/upload-artifact 로 reqcheck-report.md 업로드
  8. PR에 리포트 내용 코멘트 달기 (github-script 사용)
```

**저장:** `.github\workflows\ci.yml` 과 `.github\workflows\check.yml`

---

## 6-C. GitHub Actions Secrets 설정

**Copilot Chat에 붙여넣기:**

```
GitHub Actions에서 reqcheck를 사용하기 위해
Repository Secrets를 설정하는 방법을 알려줘.

설정할 Secrets:
- REQCHECK_JIRA_URL: Jira Cloud URL (예: https://yourcompany.atlassian.net)
- REQCHECK_JIRA_EMAIL: Jira 로그인 이메일
- REQCHECK_JIRA_TOKEN: Jira API 토큰
- REQCHECK_GITHUB_PAT: GitHub Fine-grained PAT (Models:Read 권한)

reqcheck가 환경변수에서 설정을 읽도록
internal/config/config.go 를 수정해줘.

우선순위: 환경변수 > 설정 파일 ($env:USERPROFILE\.reqcheck\config.json)

환경변수 이름:
- REQCHECK_JIRA_URL
- REQCHECK_JIRA_EMAIL
- REQCHECK_JIRA_TOKEN
- REQCHECK_GITHUB_PAT
- REQCHECK_MODEL (AI 모델명, 없으면 기본값 사용)
```

**저장:** `internal\config\config.go` 업데이트

**확인:**
```powershell
go build ./...
go test ./internal/config/...
```

---

## 6-D. 실제 환경 배포 확인 (강사 시연)

**이 단계는 실제 Jira + GitHub 환경이 필요합니다.**

**step 1: 설정 초기화**
```powershell
.\reqcheck.exe init
```
(토큰 입력 시 화면에 표시 안 됨)

**step 2: Jira 이슈 확인**
```powershell
.\reqcheck.exe jira get PROJ-123
```

**step 3: PR diff 확인**
```powershell
.\reqcheck.exe pr diff https://github.com/org/repo/pull/456
```

**step 4: 최종 평가**
```powershell
.\reqcheck.exe check PROJ-123 https://github.com/org/repo/pull/456
```

또는 PR URL을 생략하면 Jira 이슈에서 자동 추출:
```powershell
.\reqcheck.exe check PROJ-123
```

**생성된 리포트 확인:**
```powershell
Get-Content reqcheck-report.md
```

---

## 전체 프로젝트 파일 구조 참고

```
reqcheck/
├── main.go
├── go.mod
├── go.sum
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
│   │   ├── types.go
│   │   ├── client.go
│   │   ├── adf.go
│   │   ├── adf_test.go
│   │   ├── extractor.go
│   │   └── extractor_test.go
│   ├── github/
│   │   ├── urlparser.go
│   │   ├── urlparser_test.go
│   │   ├── cache.go
│   │   ├── cache_test.go
│   │   └── mcp.go
│   ├── models/
│   │   ├── types.go
│   │   ├── client.go
│   │   ├── evaluator.go
│   │   └── evaluator_test.go
│   └── report/
│       ├── writer.go
│       └── writer_test.go
├── testdata/
│   ├── fixture-diff.txt
│   └── fixture-jira.json
└── .github/
    └── workflows/
        ├── ci.yml
        └── check.yml
```

---

## 이 단계 완료 기준

- [ ] `go test ./... -v` 전체 테스트 통과
- [ ] `.github/workflows/ci.yml` 생성됨
- [ ] `.github/workflows/check.yml` 생성됨
- [ ] 환경변수로 설정 오버라이드 동작
- [ ] GitHub Actions push 시 자동 빌드 성공
- [ ] PR 생성 시 reqcheck 자동 실행 및 코멘트 등록

## 수고하셨습니다! 🎉

reqcheck CLI가 완성되었습니다.
Copilot 프롬프트만으로 Go 언어 CLI 도구를 처음부터 끝까지 만들었습니다.
