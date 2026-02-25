# Step 5: 리포트 생성 + check 통합 커맨드

> **사용 방법:** 아래 프롬프트들을 Copilot Chat에 순서대로 복사해서 붙여넣으세요.
> 이 단계가 끝나면 reqcheck가 완성됩니다!
>
> 🖥️ **실습 환경:** Windows 11 | PowerShell | VS Code

---

## 5-A. Markdown 리포트 생성기

**Copilot Chat에 붙여넣기:**

```
Go로 AI 평가 결과를 Markdown 파일로 저장하는 함수를
internal/report/writer.go 에 만들어줘.

함수: Write(issue *jira.JiraIssue, report *models.EvalReport, outputPath string) error

[생성할 Markdown 형식]
# reqcheck 결과 보고서

**이슈:** {issue.Key} — {issue.Fields.Summary}
**평가 시각:** 현재 시간 (time.Now().Format("2006-01-02 15:04:05"))
**최종 판정:** PASS ✅ / PARTIAL ⚠️ / FAIL ❌

---

## AC별 결과

| # | 내용 | 결과 | 근거 |
|---|------|------|------|
| 1 | {Description} | ✅ PASS | {Evidence} |
| 2 | {Description} | ❌ FAIL | {Evidence} |

(ACResults 를 range 로 순회해서 행 추가)

---

## 미충족 항목
(Gaps 가 없으면 이 섹션 생략)
- {gap1}
- {gap2}

---

## 리뷰어 질문
(Questions 가 없으면 이 섹션 생략)
1. {question1}
2. {question2}

---
*이 보고서는 reqcheck에 의해 자동 생성되었습니다.*

판정별 이모지:
- PASS -> "✅"
- PARTIAL -> "⚠️"
- FAIL -> "❌"
- 그 외 -> "❓"

outputPath 가 비어있으면 기본값: "reqcheck-report.md"
파일이 이미 있으면 덮어씀.
```

**저장:** `internal\report\writer.go`

**확인:**
```powershell
go build ./...
```

---

## 5-B. check 통합 커맨드 (메인 기능!)

**Copilot Chat에 붙여넣기:**

```
Go로 reqcheck의 핵심 기능인 check 커맨드를
cmd/check.go 에 만들어줘.

cobra 커맨드 이름: "check"
사용법: reqcheck check JIRA-KEY [GITHUB-PR-URL] [flags]

인자:
- JIRA-KEY (필수): Jira 이슈 키
- GITHUB-PR-URL (선택): PR URL을 직접 지정할 때 사용.
  생략하면 Jira 이슈의 설명/댓글에서 자동으로 PR URL을 추출합니다.

플래그:
- --output (-o): 리포트 파일 경로 (기본값 "reqcheck-report.md")
- --no-cache: diff 캐시 사용 안 함
- --model (-m): 사용할 AI 모델 (기본값 "openai/gpt-4.1")

[실행 흐름]
1. config.Load() 로 설정 로드 (없으면 "reqcheck init 을 먼저 실행하세요" 에러)
2. --model 플래그가 있으면 cfg.Model 덮어쓰기
3. Jira 이슈 가져오기: jira.GetIssue(cfg, jiraKey)
4. Jira 이슈 출력: fmt.Printf("🎫 이슈: %s — %s\n", ...)
5. PR URL 결정:
   - 인자로 PR URL이 제공되면 그것을 사용
   - 인자가 없으면 jira.ExtractPRURLs(issue) 로 자동 추출
   - PR URL을 찾을 수 없으면 에러 출력 후 종료
6. PR diff 가져오기:
   - --no-cache 없으면 cache.Load(prURL) 로 먼저 캐시 확인
   - 캐시 없으면 mcp.GetPRDiff(cfg, owner, repo, prNumber) 로 가져오기
   - 가져오면 cache.Save(prURL, diff) 로 저장
7. diff 길이 출력: fmt.Printf("📄 diff: %d자\n", len(diff))
8. AI 평가: models.Evaluate(cfg, issue, diff)
9. 리포트 저장: report.Write(issue, evalReport, outputFile)
10. 결과 출력:
   fmt.Printf("\n✅ 리포트 저장됨: %s\n", outputFile)
   fmt.Printf("📊 최종 판정: %s\n", evalReport.Verdict)
11. Exit code:
   - Verdict == "PASS" -> os.Exit(0)
   - Verdict == "PARTIAL" -> os.Exit(2)
   - Verdict == "FAIL" -> os.Exit(2)
   - 에러 -> os.Exit(3)

[PR URL 파싱]
github.ParsePRURL(prURL) 함수를 써서 owner, repo, prNumber 추출
파싱 실패시 "올바른 GitHub PR URL 형식: https://github.com/owner/repo/pull/숫자" 출력 후 종료

[각 단계 진행 표시]
fmt.Println("🔍 Jira 이슈 조회 중...")
fmt.Println("📂 PR diff 가져오는 중...")
fmt.Println("🤖 AI 분석 중... (시간이 걸릴 수 있습니다)")
fmt.Println("📝 리포트 작성 중...")
```

**저장:** `cmd\check.go`

**root.go 에 커맨드 등록 (Copilot Chat에 붙여넣기):**

```
Go 파일 cmd/root.go 를 열고 rootCmd.AddCommand 에
checkCmd 를 추가해줘.
```

**확인:**
```powershell
go build ./...
.\reqcheck.exe check --help
```

---

## 5-C. 전체 동작 최종 확인

**Copilot Chat에 붙여넣기:**

```
Go reqcheck 프로젝트의 전체 명령어 목록을 확인하고 싶어.
아래 코드를 실행하는 방법을 알려줘:
go run . --help
go run . init --help
go run . jira --help
go run . pr --help
go run . check --help
```

**빌드 및 로컬 설치:**
```powershell
go build -o reqcheck.exe .
Move-Item reqcheck.exe $env:USERPROFILE\go\bin\reqcheck.exe
```

---

## 5-D. fixture 모드로 전체 테스트

**이 단계는 REQCHECK_FIXTURE=1 로 실제 API 없이 테스트합니다.**

**먼저 fixture 파일 준비 (Copilot Chat에 붙여넣기):**

```
reqcheck 개발을 위한 테스트용 fixture 파일들을 만들어줘.

testdata/fixture-diff.txt: 간단한 Go 파일 추가 PR diff 예시
testdata/fixture-jira.json: Jira 이슈 JSON 예시
  (key: "TEST-123", summary: "로그인 기능 구현",
   description은 ADF 형식으로 "사용자가 이메일/비밀번호로 로그인할 수 있어야 한다" 포함)
```

**fixture 모드 실행:**

```powershell
$env:REQCHECK_FIXTURE = "1"

# PR URL 직접 지정
.\reqcheck.exe check TEST-123 https://github.com/owner/repo/pull/1

# 또는 PR URL 자동 추출 (Jira 이슈에서)
.\reqcheck.exe check TEST-123

# 환경변수 해제 (테스트 후)
Remove-Item Env:\REQCHECK_FIXTURE
```

---

## 이 단계 완료 기준

- [ ] `go build ./...` 성공
- [ ] `reqcheck check --help` 에 올바른 Usage 표시
- [ ] `reqcheck check JIRA-KEY` 또는 `reqcheck check JIRA-KEY PR-URL` 실행 시 각 단계 진행 메시지 출력
- [ ] `reqcheck-report.md` 파일이 생성됨
- [ ] Markdown 리포트에 판정 결과가 표 형식으로 있음
- [ ] PASS=0, PARTIAL/FAIL=2 Exit code 동작
- [ ] fixture 모드에서 실제 API 없이 테스트 가능
